using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using System;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class MerchantController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public MerchantController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet("{merchantId}/orders")]
        public async Task<IActionResult> GetPendingOrders(Guid merchantId)
        {
            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.Product)
                .Where(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending)
                .ToListAsync();

            return Ok(orders);
        }

        [HttpGet("all/orders")]
        public async Task<IActionResult> GetAllPendingOrders()
        {
            var orders = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.Product)
                .Where(o => o.Status == OrderStatus.Pending)
                .ToListAsync();

            return Ok(orders);
        }

        public class OrderItemUpdateDto
        {
            public Guid OrderItemId { get; set; }
            public int NewQuantity { get; set; }
        }

        [HttpPut("order/{orderId}/update")]
        public async Task<IActionResult> UpdateOrderPartialFulfillment(Guid orderId, [FromBody] List<OrderItemUpdateDto> updates)
        {
            var order = await _context.Orders
                .Include(o => o.OrderItems)
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null || order.Status != OrderStatus.Pending)
                return NotFound("Order not found or not pending.");

            foreach (var update in updates)
            {
                var item = order.OrderItems.FirstOrDefault(i => i.Id == update.OrderItemId);
                if (item != null)
                {
                    item.FulfilledQuantity = update.NewQuantity;
                }
            }

            // Recalculate FinalTotalIQD
            decimal newTotalUsd = 0;
            foreach (var item in order.OrderItems)
            {
                newTotalUsd += item.LockedPriceUSD * item.FulfilledQuantity;
            }

            order.FinalTotalIQD = newTotalUsd * order.ExchangeRateAtCheckout;

            await _context.SaveChangesAsync();

            return Ok(order);
        }

        [HttpPost("order/{orderId}/accept")]
        public async Task<IActionResult> AcceptOrder(Guid orderId)
        {
            var order = await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.Product)
                .FirstOrDefaultAsync(o => o.Id == orderId);

            if (order == null) return NotFound("Order not found.");

            order.Status = OrderStatus.Processing;
            await _context.SaveChangesAsync();

            return Ok(order);
        }
    }
}
