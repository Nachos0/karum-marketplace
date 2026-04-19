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
            public string RetailerId { get; set; } = string.Empty; // Sent from Flutter session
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
            var rId = Guid.TryParse(request.RetailerId, out var prId) ? prId : await _context.Retailers.Select(r => r.Id).FirstOrDefaultAsync();

            var order = new Order
            {
                Id = Guid.NewGuid(),
                MerchantId = mId,
                RetailerId = rId,
                OrderDate = DateTime.UtcNow,
                Status = OrderStatus.Pending,
                ExchangeRateAtCheckout = 1320m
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

        // GET /api/orders/retailer/{retailerId} — mobile order history
        [HttpGet("retailer/{retailerId}")]
        public async Task<IActionResult> GetRetailerOrders(Guid retailerId)
        {
            var orders = await _context.Orders
                .Where(o => o.RetailerId == retailerId)
                .Include(o => o.OrderItems)
                    .ThenInclude(oi => oi.Product)
                .Include(o => o.Merchant)
                .OrderByDescending(o => o.OrderDate)
                .Select(o => new {
                    o.Id,
                    o.OrderDate,
                    o.FinalTotalIQD,
                    o.ExchangeRateAtCheckout,
                    Status = o.Status.ToString(),
                    MerchantName = o.Merchant != null ? o.Merchant.BusinessName : "",
                    ItemCount = o.OrderItems.Count,
                    Items = o.OrderItems.Select(oi => new {
                        oi.Id,
                        ProductName = oi.Product != null ? oi.Product.Name : "",
                        oi.RequestedQuantity,
                        oi.FulfilledQuantity,
                        oi.LockedPriceUSD
                    })
                })
                .ToListAsync();
            return Ok(orders);
        }
    }
}
