using System;
using Microsoft.AspNetCore.Mvc;
using System.Threading.Tasks;
using Karum.Api.Services;
using Karum.Api.DTOs;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class MerchantController : ControllerBase
    {
        private readonly IMerchantService _merchantService;

        public MerchantController(IMerchantService merchantService)
        {
            _merchantService = merchantService;
        }

        [HttpPost("product")]
        public async Task<IActionResult> CreateProduct([FromBody] CreateProductDto dto)
        {
            var product = await _merchantService.CreateProductAsync(dto);
            return Ok(product);
        }

        [HttpGet("{merchantId}/orders/pending")]
        public async Task<IActionResult> GetPendingOrders(Guid merchantId)
        {
            var orders = await _merchantService.GetPendingOrdersAsync(merchantId);
            return Ok(orders);
        }

        [HttpPost("order-item/quantity")]
        public async Task<IActionResult> UpdateQuantity([FromBody] UpdateQuantityDto dto)
        {
            await _merchantService.UpdateOrderItemQuantityAsync(dto);
            return Ok();
        }

        [HttpPost("order/{orderId}/accept")]
        public async Task<IActionResult> AcceptOrder(Guid orderId)
        {
            await _merchantService.AcceptOrderAsync(orderId);
            return Ok();
        }
    }
}
