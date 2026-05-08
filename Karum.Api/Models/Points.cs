using System;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum PointsTransactionType
    {
        Earned,
        Redeemed,
        Adjusted
    }

    public class RetailerPoints
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Retailer? Retailer { get; set; }
        public int Balance { get; set; } = 0;
        public int NextRewardThreshold { get; set; } = 500;
        public DateTime LastUpdatedAt { get; set; } = DateTime.UtcNow;
    }

    public class PointsTransaction
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Retailer? Retailer { get; set; }
        public PointsTransactionType Type { get; set; }
        public int Points { get; set; }
        public string Description { get; set; } = string.Empty;
        public Guid? OrderId { get; set; }
        public Order? Order { get; set; }
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
