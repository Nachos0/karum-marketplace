using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.DTOs;
using Karum.Api.Models;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class RetailerController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public RetailerController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet("catalog")]
        public async Task<IActionResult> GetCatalog()
        {
            var products = await _context.Products
                .Select(p => new
                {
                    p.Id,
                    p.NameAr,
                    p.BasePriceUSD,
                    p.MerchantId
                })
                .ToListAsync();

            return Ok(products);
        }

        [HttpPost("checkout")]
        public async Task<IActionResult> Checkout([FromBody] CheckoutRequestDto request)
        {
            if (request.Items == null || !request.Items.Any())
                return BadRequest("Cart is empty.");

            var productIds = request.Items.Select(i => i.ProductId).ToList();
            var products = await _context.Products
                .Include(p => p.PriceTiers)
                .Where(p => productIds.Contains(p.Id))
                .ToListAsync();

            if (products.Count != productIds.Count)
                return BadRequest("One or more invalid product IDs provided.");

            // CRITICAL LOGIC 1: Single Merchant Verification
            if (products.Any(p => p.MerchantId != request.MerchantId))
                return BadRequest("Mixed merchant cart is not allowed.");

            // Verify Merchant Minimum Order
            var merchant = await _context.Merchants.FindAsync(request.MerchantId);
            if (merchant == null) return NotFound("Merchant not found");

            // Fetch Live Exchange Rate
            var exchangeRateRecord = await _context.ExchangeRates.OrderByDescending(e => e.CreatedAt).FirstOrDefaultAsync();
            var exchangeRate = exchangeRateRecord?.USDtoIQD ?? 1310m;

            var order = new Order
            {
                RetailerId = request.RetailerId,
                MerchantId = request.MerchantId,
                Status = OrderStatus.Pending,
                ExchangeRateAtCheckout = exchangeRate,
                DeliveryZoneId = request.DeliveryZoneId,
                DeliveryAddress = request.DeliveryAddress ?? "",
                Notes = request.Notes ?? "",
            };

            decimal totalNetIQD = 0m;

            foreach (var item in request.Items)
            {
                var product = products.First(p => p.Id == item.ProductId);
                
                // Tier pricing resolution
                decimal resolvedBasePriceIQD = product.BasePriceIQD > 0 ? product.BasePriceIQD : (product.BasePriceUSD * exchangeRate);
                
                // If it has tiers, check tiers
                var applicableTier = product.PriceTiers
                    .Where(t => item.Quantity >= t.MinQuantity)
                    .OrderByDescending(t => t.MinQuantity)
                    .FirstOrDefault();

                if (applicableTier != null)
                {
                    resolvedBasePriceIQD = applicableTier.PriceIQD;
                }

                // Apply Promotions if any
                var activePromo = await _context.Promotions
                    .FirstOrDefaultAsync(p => p.ProductId == product.Id && p.IsActive && p.StartsAt <= System.DateTime.UtcNow && p.EndsAt >= System.DateTime.UtcNow);

                if (activePromo != null)
                {
                    if (activePromo.DiscountType == DiscountType.Percentage)
                        resolvedBasePriceIQD = resolvedBasePriceIQD - (resolvedBasePriceIQD * (activePromo.DiscountValue / 100));
                    else if (activePromo.DiscountType == DiscountType.FixedIQD)
                        resolvedBasePriceIQD = System.Math.Max(0, resolvedBasePriceIQD - activePromo.DiscountValue);
                }

                var subtotalIQD = resolvedBasePriceIQD * item.Quantity;
                totalNetIQD += subtotalIQD;

                order.OrderItems.Add(new OrderItem
                {
                    ProductId = product.Id,
                    ProductName = product.NameAr,
                    Unit = product.Unit,
                    Quantity = item.Quantity,
                    RequestedQuantity = item.Quantity,
                    FulfilledQuantity = item.Quantity,
                    UnitPriceIQD = resolvedBasePriceIQD,
                    SubtotalIQD = subtotalIQD,
                    LockedPriceUSD = resolvedBasePriceIQD / exchangeRate // Reverse derive for legacy
                });
            }

            if (totalNetIQD < merchant.MinimumOrderValueIQD)
                return BadRequest($"Minimum order value for this merchant is {merchant.MinimumOrderValueIQD} IQD.");

            order.TotalAmountIQD = totalNetIQD;
            decimal finalBillIQD = totalNetIQD;

            // Handle Wallet Deduction
            if (request.UseWalletBalance)
            {
                var wallet = await _context.Wallets.FirstOrDefaultAsync(w => w.UserId == request.RetailerId);
                if (wallet != null && wallet.BalanceIQD > 0)
                {
                    decimal deduction = System.Math.Min(finalBillIQD, wallet.BalanceIQD);
                    finalBillIQD -= deduction;
                    wallet.BalanceIQD -= deduction;
                    
                    _context.WalletTransactions.Add(new WalletTransaction
                    {
                        WalletId = wallet.Id,
                        Type = WalletTransactionType.Debit,
                        AmountIQD = deduction,
                        BalanceAfterIQD = wallet.BalanceIQD,
                        SourceType = WalletSourceType.AdminCredit, // Generic for now
                        Notes = $"Deducted for Order {order.Id}"
                    });
                }
            }

            order.FinalTotalIQD = finalBillIQD;

            // Payment Method Logic
            if (Enum.TryParse<PaymentMethod>(request.PaymentMethod, true, out var paymentMethod))
            {
                order.PaymentMethod = paymentMethod;

                if (paymentMethod == PaymentMethod.Credit)
                {
                    var credit = await _context.RetailerCredits.FirstOrDefaultAsync(c => c.RetailerId == request.RetailerId);
                    if (credit == null) return BadRequest("Credit account not initialized.");

                    var availableCredit = credit.CreditLimitIQD - credit.UsedCreditIQD;
                    if (finalBillIQD > availableCredit)
                        return BadRequest($"Insufficient credit. Available: {availableCredit} IQD.");
                    
                    credit.UsedCreditIQD += finalBillIQD;
                    _context.CreditTransactions.Add(new CreditTransaction
                    {
                        RetailerId = request.RetailerId,
                        OrderId = order.Id,
                        Type = CreditTransactionType.Debit,
                        AmountIQD = finalBillIQD,
                        BalanceAfterIQD = credit.UsedCreditIQD,
                        Notes = "Credit utilized for order"
                    });
                }
            }

            _context.Orders.Add(order);
            await _context.SaveChangesAsync();

            return Ok(new 
            { 
                OrderId = order.Id, 
                FinalTotalIQD = order.FinalTotalIQD, 
                OriginalTotalIQD = order.TotalAmountIQD 
            });
        }
    }
}
