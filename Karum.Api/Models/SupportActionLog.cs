using System;

namespace Karum.Api.Models
{
    public class SupportActionLog
    {
        public int Id { get; set; }
        public DateTime Timestamp { get; set; } = DateTime.UtcNow;
        public string Action { get; set; } = string.Empty;
        public string EntityType { get; set; } = string.Empty;
        public string EntityId { get; set; } = string.Empty;
        public string? Metadata { get; set; }
        public string? ActorUserId { get; set; }
        public string? ActorName { get; set; }
    }
}
