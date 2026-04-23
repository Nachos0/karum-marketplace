using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.DTOs;
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace Karum.Api.Services
{
    public class MerchantService : IMerchantService
    {
        private readonly KarumDbContext _context;

        public MerchantService(KarumDbContext context)
        {
            _context = context;
        }

        public async Task<Product> CreateProductAsync(CreateProductDto dto)
        {
            var product = new Product
            {
                MerchantId = dto.MerchantId,
                NameAr = dto.Name,
                Description = dto.Description,
                BasePriceUSD = dto.BasePriceUSD,
                StockQuantity = dto.StockQuantity,
                ImageUrl = dto.ImageUrl,
                IsActive = true
            };

            _context.Products.Add(product);
            await _context.SaveChangesAsync();
            return product;
        }

        public async Task<List<Order>> GetPendingOrdersAsync(Guid merchantId)
        {
            return await _context.Orders
                .Include(o => o.OrderItems)
                .ThenInclude(oi => oi.Product)
                .Where(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending)
                .ToListAsync();
        }

        public async Task UpdateOrderItemQuantityAsync(UpdateQuantityDto dto)
        {
            var orderItem = await _context.OrderItems
                .Include(oi => oi.Order)
                .ThenInclude(o => o.OrderItems)
                .FirstOrDefaultAsync(oi => oi.Id == dto.OrderItemId);

            if (orderItem != null && orderItem.Order?.Status == OrderStatus.Pending)
            {
                orderItem.FulfilledQuantity = dto.NewQuantity;

                var newTotal = orderItem.Order.OrderItems.Sum(oi => oi.FulfilledQuantity * oi.LockedPriceUSD) * orderItem.Order.ExchangeRateAtCheckout;
                
                orderItem.Order.FinalTotalIQD = newTotal;
                
                await _context.SaveChangesAsync();
            }
        }

        public async Task AcceptOrderAsync(Guid orderId)
        {
            var order = await _context.Orders.FirstOrDefaultAsync(o => o.Id == orderId);
            if (order != null && order.Status == OrderStatus.Pending)
            {
                order.Status = OrderStatus.Preparing;
                await _context.SaveChangesAsync();
            }
        }
    }
}
