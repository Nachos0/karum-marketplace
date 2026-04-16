using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Karum.Api.DTOs;
using Karum.Api.Models;

namespace Karum.Api.Services
{
    public interface IMerchantService
    {
        Task<Product> CreateProductAsync(CreateProductDto dto);
        Task<List<Order>> GetPendingOrdersAsync(Guid merchantId);
        Task UpdateOrderItemQuantityAsync(UpdateQuantityDto dto);
        Task AcceptOrderAsync(Guid orderId);
    }
}
