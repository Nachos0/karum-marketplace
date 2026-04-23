using System;

namespace Karum.Api.Models
{
    public enum DisputeType
    {
        WrongProduct,
        NotDelivered,
        QualityIssue,
        PaymentDispute
    }

    public enum DisputeStatus
    {
        Open,
        UnderReview,
        Resolved,
        Rejected
    }

    public class Dispute
    {
        public int Id { get; set; }
        public Guid OrderId { get; set; }
        public Guid RaisedByUserId { get; set; }
        
        public DisputeType Type { get; set; }
        public string Description { get; set; } = string.Empty;
        public string PhotoUrl { get; set; } = string.Empty;
        
        public DisputeStatus Status { get; set; } = DisputeStatus.Open;
        
        public string Resolution { get; set; } = string.Empty;
        public DateTime? ResolvedAt { get; set; }
        public Guid? ResolvedByAdminId { get; set; }

        public Order? Order { get; set; }
        public User? RaisedByUser { get; set; }
        public SuperAdmin? ResolvedByAdmin { get; set; }
    }
}
