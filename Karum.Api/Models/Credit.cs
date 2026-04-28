using System;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    public class RetailerCredit
    {
        public int Id { get; set; }
        public Guid RetailerId { get; set; }
        
        public decimal CreditLimitIQD { get; set; } = 0;
        public decimal UsedCreditIQD { get; set; } = 0;
        public decimal AvailableCreditIQD { get; set; } // computed property or just mapped
        public int CreditScore { get; set; } = 50;
        
        public DateTime LastUpdatedAt { get; set; } = DateTime.UtcNow;

        public Retailer? Retailer { get; set; }
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum CreditTransactionType
    {
        Debit,
        Credit,
        Repayment
    }

    public class CreditTransaction
    {
        public int Id { get; set; }
        public Guid RetailerId { get; set; }
        public Guid? OrderId { get; set; }
        
        public CreditTransactionType Type { get; set; }
        public decimal AmountIQD { get; set; }
        public decimal BalanceAfterIQD { get; set; }
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public string Notes { get; set; } = string.Empty;

        public Retailer? Retailer { get; set; }
        public Order? Order { get; set; }
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum RepaymentStatus
    {
        Pending,
        Paid,
        Overdue
    }

    public class RepaymentSchedule
    {
        public int Id { get; set; }
        public Guid RetailerId { get; set; }
        public Guid OrderId { get; set; }
        
        public DateTime DueDate { get; set; }
        public decimal AmountIQD { get; set; }
        public RepaymentStatus Status { get; set; } = RepaymentStatus.Pending;
        
        public DateTime? PaidAt { get; set; }

        public Retailer? Retailer { get; set; }
        public Order? Order { get; set; }
    }
}
