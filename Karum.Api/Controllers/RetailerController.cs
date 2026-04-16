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
                    p.Name,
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
            {
                return BadRequest("Cart is empty.");
            }

            var productIds = request.Items.Select(i => i.ProductId).ToList();
            
            var products = await _context.Products
                .Where(p => productIds.Contains(p.Id))
                .ToListAsync();

            if (products.Count != productIds.Count)
            {
                return BadRequest("One or more invalid product IDs provided.");
            }

            // CRITICAL LOGIC 1: Single Merchant Verification
            if (products.Any(p => p.MerchantId != request.MerchantId))
            {
                return BadRequest("Mixed merchant cart is not allowed.");
            }

            // CRITICAL LOGIC 2: Reference Currency Engine
            decimal exchangeRate = 1310m;
            decimal totalUSD = 0m;

            var order = new Order
            {
                RetailerId = request.RetailerId,
                MerchantId = request.MerchantId,
                Status = OrderStatus.Pending,
                ExchangeRateAtCheckout = exchangeRate,
            };

            foreach (var item in request.Items)
            {
                var product = products.First(p => p.Id == item.ProductId);
                totalUSD += product.BasePriceUSD * item.Quantity;

                order.OrderItems.Add(new OrderItem
                {
                    ProductId = product.Id,
                    RequestedQuantity = item.Quantity,
                    FulfilledQuantity = item.Quantity,
                    LockedPriceUSD = product.BasePriceUSD
                });
            }

            order.FinalTotalIQD = totalUSD * exchangeRate;

            _context.Orders.Add(order);
            await _context.SaveChangesAsync();

            return Ok(new { OrderId = order.Id, FinalTotalIQD = order.FinalTotalIQD });
        }
    }
}
