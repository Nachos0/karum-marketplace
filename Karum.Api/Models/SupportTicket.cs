using System;
using System.Collections.Generic;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum SupportTicketStatus
    {
        Open,
        InProgress,
        WaitingCustomer,
        Resolved,
        Closed
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum SupportTicketPriority
    {
        Low,
        Normal,
        High,
        Urgent
    }

    public class SupportTicket
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Retailer? Retailer { get; set; }
        public Guid? OrderId { get; set; }
        public Order? Order { get; set; }
        public string? OrderNumber { get; set; }
        public string Subject { get; set; } = string.Empty;
        public string Category { get; set; } = string.Empty;
        public string Source { get; set; } = "HelpCenter";
        public SupportTicketPriority Priority { get; set; } = SupportTicketPriority.Normal;
        public SupportTicketStatus Status { get; set; } = SupportTicketStatus.Open;
        public Guid? AssignedToAdminId { get; set; }
        public SuperAdmin? AssignedToAdmin { get; set; }
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
        public ICollection<SupportTicketMessage> Messages { get; set; } = new List<SupportTicketMessage>();
    }

    public class SupportTicketMessage
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid TicketId { get; set; }
        public SupportTicket? Ticket { get; set; }
        public Guid SenderUserId { get; set; }
        public User? SenderUser { get; set; }
        public bool IsFromSupportAgent { get; set; } = false;
        public bool IsInternalNote { get; set; } = false;
        public string Message { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
