using System;

namespace Karum.Api.Models
{
    public enum DiscountType
    {
        Percentage,
        FixedIQD
    }

    public class Promotion
    {
        public int Id { get; set; }
        public Guid MerchantId { get; set; }
        public Guid ProductId { get; set; }
        
        public DiscountType DiscountType { get; set; }
        public decimal DiscountValue { get; set; }
        
        public DateTime StartsAt { get; set; }
        public DateTime EndsAt { get; set; }
        
        public int? MaxRedemptions { get; set; }
        public int RedeemedCount { get; set; } = 0;
        
        public bool IsActive { get; set; } = true;
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public Merchant? Merchant { get; set; }
        public Product? Product { get; set; }
    }
}
