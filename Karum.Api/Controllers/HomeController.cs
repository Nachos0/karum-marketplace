using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Security.Claims;
using System;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class HomeController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public HomeController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<IActionResult> GetHomeData()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                Guid userId = Guid.Empty;
                var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
                if (!string.IsNullOrEmpty(userIdString))
                    Guid.TryParse(userIdString, out userId);

                var exchangeRateRecord = await _context.ExchangeRates.OrderByDescending(e => e.CreatedAt).FirstOrDefaultAsync();
                var exchangeRate = exchangeRateRecord?.USDtoIQD ?? 1310m;

                object? userOverview = null;
                if (userId != Guid.Empty)
                {
                    var retailer = await _context.Retailers.FindAsync(userId);
                    var wallet = await _context.Wallets.FirstOrDefaultAsync(w => w.UserId == userId);
                    var credit = await _context.RetailerCredits.FirstOrDefaultAsync(c => c.RetailerId == userId);

                    if (retailer != null)
                    {
                        userOverview = new
                        {
                            FullName = retailer.FullName,
                            WalletBalanceIQD = wallet?.BalanceIQD ?? 0,
                            CreditLimitIQD = credit?.CreditLimitIQD ?? 0,
                            AvailableCreditIQD = credit != null ? (credit.CreditLimitIQD - credit.UsedCreditIQD) : 0,
                            ReputationScore = retailer.ReputationScore
                        };
                    }
                }

                var activePromotions = await _context.Promotions
                    .Include(p => p.Product)
                    .ThenInclude(p => p.Merchant)
                    .Where(p => p.IsActive && p.StartsAt <= DateTime.UtcNow && p.EndsAt >= DateTime.UtcNow && p.Product != null && p.Product.IsActive)
                    .Take(10)
                    .ToListAsync();

                var flashDeals = activePromotions.Select(p => new
                {
                    ProductId = p.ProductId,
                    NameAr = p.Product?.NameAr,
                    BasePriceUSD = p.Product?.BasePriceUSD,
                    BasePriceIQD = (p.Product?.BasePriceUSD * exchangeRate) ?? 0,
                    DiscountType = p.DiscountType.ToString(),
                    DiscountValue = p.DiscountValue,
                    MerchantName = p.Merchant?.StoreName,
                    ImageUrl = p.Product?.ImageUrl,
                    EndsAt = p.EndsAt
                });

                var topMerchants = await _context.Merchants
                    .Where(m => m.IsActive && (m.VerificationStatus == VerificationStatus.Premium || m.VerificationStatus == VerificationStatus.Verified))
                    .Take(10)
                    .Select(m => new
                    {
                        m.Id,
                        m.StoreName,
                        m.LogoUrl,
                        m.BannerUrl,
                        m.City
                    })
                    .ToListAsync();

                var reorderSuggestions = Enumerable.Empty<object>();
                if (userId != Guid.Empty)
                {
                    var pastOrderItems = await _context.OrderItems
                        .Include(oi => oi.Order)
                        .Include(oi => oi.Product)
                        .Where(oi => oi.Order != null && oi.Order.RetailerId == userId)
                        .Select(oi => oi.Product)
                        .Where(p => p != null && p.IsActive)
                        .Distinct()
                        .Take(5)
                        .ToListAsync();

                    reorderSuggestions = pastOrderItems.Select(p => new
                    {
                        p!.Id,
                        p.NameAr,
                        p.BasePriceUSD,
                        BasePriceIQD = p.BasePriceUSD * exchangeRate,
                        p.ImageUrl,
                        p.StockQuantity,
                        p.MerchantId
                    });
                }

                return Ok(new
                {
                    ExchangeRateIQD = exchangeRate,
                    UserOverview = userOverview,
                    FlashDeals = flashDeals,
                    TopMerchants = topMerchants,
                    ReorderSuggestions = reorderSuggestions
                });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }
    }
}
