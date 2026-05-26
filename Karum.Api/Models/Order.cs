using System;
using System.Collections.Generic;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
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

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum PaymentMethod
    {
        COD,
        Credit,
        Wallet
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum PaymentStatus
    {
        Pending,
        Paid,
        Overdue
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum OrderSource
    {
        RetailerApp,
        PrivateLink,
        MarketplaceApp
    }

    public class Order
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Guid MerchantId { get; set; }

        // Human-readable order number: KRM-YYYYMMDD-XXXXXXXX (randomized token generated in OrdersController)
        public string OrderNumber { get; set; } = string.Empty;

        public DateTime OrderDate { get; set; } = DateTime.UtcNow;
        public decimal TotalAmountIQD { get; set; }
        public decimal FinalTotalIQD { get; set; }
        public decimal ExchangeRateAtCheckout { get; set; }
        
        public OrderStatus Status { get; set; } = OrderStatus.Pending;
        public DateTime StatusUpdatedAt { get; set; } = DateTime.UtcNow;
        
        public PaymentMethod PaymentMethod { get; set; } = PaymentMethod.COD;
        public PaymentStatus PaymentStatus { get; set; } = PaymentStatus.Pending;
        public OrderSource Source { get; set; } = OrderSource.RetailerApp;
        
        public int? DeliveryZoneId { get; set; }
        public DeliveryZone? DeliveryZone { get; set; }
        
        public string DeliveryAddress { get; set; } = string.Empty;
        public string GuestRetailerName { get; set; } = string.Empty;
        public string GuestRetailerPhone { get; set; } = string.Empty;
        public string GuestShopName { get; set; } = string.Empty;
        public string GuestArea { get; set; } = string.Empty;
        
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
