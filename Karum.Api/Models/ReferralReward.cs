using System;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum RewardStatus
    {
        Pending,
        Credited,
        Expired
    }

    public class ReferralReward
    {
        public int Id { get; set; }
        
        public Guid ReferrerId { get; set; }
        public Guid ReferredId { get; set; }
        
        public decimal RewardAmountIQD { get; set; } = 10000;
        public RewardStatus Status { get; set; } = RewardStatus.Pending;
        
        public int TriggerOrderCount { get; set; } = 3;
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public User? Referrer { get; set; }
        public User? Referred { get; set; }
    }
}
