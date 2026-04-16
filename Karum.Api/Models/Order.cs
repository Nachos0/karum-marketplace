using System;
using System.Collections.Generic;

namespace Karum.Api.Models
{
    public enum OrderStatus
    {
        Pending,
        Processing,
        Completed,
        Cancelled
    }

    public class Order
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Guid MerchantId { get; set; }
        public DateTime OrderDate { get; set; } = DateTime.UtcNow;
        public OrderStatus Status { get; set; } = OrderStatus.Pending;

        public decimal ExchangeRateAtCheckout { get; set; }
        public decimal FinalTotalIQD { get; set; }

        public Retailer? Retailer { get; set; }
        public Merchant? Merchant { get; set; }
        public ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();
    }
}
