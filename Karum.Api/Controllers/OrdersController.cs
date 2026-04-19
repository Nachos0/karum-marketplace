using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Collections.Generic;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class OrdersController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public OrdersController(KarumDbContext context)
        {
            _context = context;
        }

        public class OrderSubmitDto
        {
            public string MerchantId { get; set; } = string.Empty;
            public string RetailerName { get; set; } = string.Empty;
            public List<OrderItemSubmitDto> Items { get; set; } = new List<OrderItemSubmitDto>();
        }

        public class OrderItemSubmitDto
        {
            public string ProductId { get; set; } = string.Empty;
            public string ProductName { get; set; } = string.Empty;
            public int Quantity { get; set; }
        }

        [HttpPost]
        public async Task<IActionResult> SubmitOrder([FromBody] OrderSubmitDto request)
        {
            if (request == null || !request.Items.Any()) return BadRequest("Empty order.");

            var mId = Guid.TryParse(request.MerchantId, out var pmId) ? pmId : await _context.Merchants.Select(m => m.Id).FirstOrDefaultAsync();
            var rId = await _context.Retailers.Select(r => r.Id).FirstOrDefaultAsync();

            var order = new Order
            {
                Id = Guid.NewGuid(),
                MerchantId = mId,
                RetailerId = rId,
                OrderDate = DateTime.UtcNow,
                Status = OrderStatus.Pending,
                ExchangeRateAtCheckout = 1320m // Hardcoded rate dynamically applied cleanly on server
            };

            decimal totalUsd = 0;

            foreach (var item in request.Items)
            {
                var pId = Guid.TryParse(item.ProductId, out var ppId) ? ppId : Guid.Empty;
                var product = await _context.Products.FindAsync(pId);
                
                decimal priceUsd = product?.BasePriceUSD ?? 0m;
                totalUsd += (priceUsd * item.Quantity);

                order.OrderItems.Add(new OrderItem
                {
                    Id = Guid.NewGuid(),
                    OrderId = order.Id,
                    ProductId = pId == Guid.Empty ? _context.Products.Select(p => p.Id).FirstOrDefault() : pId,
                    RequestedQuantity = item.Quantity,
                    FulfilledQuantity = 0,
                    LockedPriceUSD = priceUsd
                });
            }

            order.FinalTotalIQD = totalUsd * order.ExchangeRateAtCheckout;

            _context.Orders.Add(order);
            await _context.SaveChangesAsync();

            return Ok(new { orderId = order.Id });
        }
    }
}
