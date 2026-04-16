using System;
using System.Collections.Generic;

namespace Karum.Api.DTOs
{
    public class CartItemDto
    {
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
    }

    public class CheckoutRequestDto
    {
        public Guid RetailerId { get; set; }
        public Guid MerchantId { get; set; }
        public List<CartItemDto> Items { get; set; } = new List<CartItemDto>();
    }
}
