using System;

namespace Karum.Api.Models
{
    public class RetailerAddress
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Retailer? Retailer { get; set; }
        public string Label { get; set; } = string.Empty;
        public string City { get; set; } = string.Empty;
        public string AddressLine { get; set; } = string.Empty;
        public string ContactPhone { get; set; } = string.Empty;
        public bool IsDefault { get; set; } = false;
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    }
}

