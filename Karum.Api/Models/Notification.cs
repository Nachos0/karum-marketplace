using System;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum NotificationType
    {
        NewOrder,
        StatusUpdate,
        FlashDeal,
        CreditAlert,
        RepaymentDue,
        Referral
    }

    public class Notification
    {
        public int Id { get; set; }
        public Guid UserId { get; set; }
        
        public string Title { get; set; } = string.Empty;
        public string Body { get; set; } = string.Empty;
        
        public NotificationType Type { get; set; }
        public bool IsRead { get; set; } = false;
        
        public string RelatedEntityId { get; set; } = string.Empty;
        public string RelatedEntityType { get; set; } = string.Empty;
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public User? User { get; set; }
    }
}
