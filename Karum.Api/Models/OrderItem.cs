using System;

namespace Karum.Api.Models
{
    public class OrderItem
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid OrderId { get; set; }
        public Guid ProductId { get; set; }
        public int RequestedQuantity { get; set; }
        public int FulfilledQuantity { get; set; }
        public decimal LockedPriceUSD { get; set; }

        public Order? Order { get; set; }
        public Product? Product { get; set; }
    }
}
