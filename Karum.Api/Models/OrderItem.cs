using System;

namespace Karum.Api.Models
{
    public class OrderItem
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid OrderId { get; set; }
        public Guid ProductId { get; set; }
        
        public string ProductName { get; set; } = string.Empty;
        public ProductUnit Unit { get; set; } = ProductUnit.Piece;
        
        public int Quantity { get; set; }
        public int RequestedQuantity { get; set; }
        public int FulfilledQuantity { get; set; }
        
        public decimal UnitPriceIQD { get; set; }
        public decimal SubtotalIQD { get; set; }
        public decimal LockedPriceUSD { get; set; }

        public Order? Order { get; set; }
        public Product? Product { get; set; }
    }
}
