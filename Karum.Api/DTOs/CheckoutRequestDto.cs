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
        public bool UseWalletBalance { get; set; } = false;
        public string PaymentMethod { get; set; } = "COD";
        public int? DeliveryZoneId { get; set; }
        public string DeliveryAddress { get; set; } = string.Empty;
        public string Notes { get; set; } = string.Empty;
    }
}
