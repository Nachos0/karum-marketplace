using System;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    public class Wallet
    {
        public int Id { get; set; }
        public Guid UserId { get; set; }
        
        public decimal BalanceIQD { get; set; } = 0;
        public DateTime LastUpdatedAt { get; set; } = DateTime.UtcNow;

        public User? User { get; set; }
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum WalletSourceType
    {
        Referral,
        Refund,
        AdminCredit,
        Promotion
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum WalletTransactionType
    {
        Credit,
        Debit
    }

    public class WalletTransaction
    {
        public int Id { get; set; }
        public int WalletId { get; set; }
        
        public WalletTransactionType Type { get; set; }
        public decimal AmountIQD { get; set; }
        public decimal BalanceAfterIQD { get; set; }
        
        public WalletSourceType SourceType { get; set; }
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public string Notes { get; set; } = string.Empty;

        public Wallet? Wallet { get; set; }
    }
}
