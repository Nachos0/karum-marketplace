using System;
using System.Collections.Generic;

namespace Karum.Api.Models
{
    public enum OrderStatus
    {
        Pending,
        Accepted,
        Preparing,
        OutForDelivery,
        Delivered,
        Cancelled,
        Disputed
    }

    public enum PaymentMethod
    {
        COD,
        Credit,
        Wallet
    }

    public enum PaymentStatus
    {
        Pending,
        Paid,
        Overdue
    }

    public class Order
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Guid MerchantId { get; set; }
        
        public DateTime OrderDate { get; set; } = DateTime.UtcNow;
        public decimal TotalAmountIQD { get; set; }
        public decimal FinalTotalIQD { get; set; }
        public decimal ExchangeRateAtCheckout { get; set; }
        
        public OrderStatus Status { get; set; } = OrderStatus.Pending;
        public DateTime StatusUpdatedAt { get; set; } = DateTime.UtcNow;
        
        public PaymentMethod PaymentMethod { get; set; } = PaymentMethod.COD;
        public PaymentStatus PaymentStatus { get; set; } = PaymentStatus.Pending;
        
        public int? DeliveryZoneId { get; set; }
        public DeliveryZone? DeliveryZone { get; set; }
        
        public string DeliveryAddress { get; set; } = string.Empty;
        
        public DateTime? ScheduledDeliveryDate { get; set; }
        public DateTime? ActualDeliveryDate { get; set; }
        
        public string CancellationReason { get; set; } = string.Empty;
        public string Notes { get; set; } = string.Empty;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public Retailer? Retailer { get; set; }
        public Merchant? Merchant { get; set; }
        public ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();
    }
}
