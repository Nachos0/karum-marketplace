using System;
using System.Collections.Generic;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum UserRole
    {
        SuperAdmin,
        Merchant,
        Retailer
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum VerificationStatus
    {
        Unverified,
        Pending,
        Verified,
        Premium,
        Rejected
    }

    public abstract class User
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public string Email { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string PhotoUrl { get; set; } = string.Empty;
        public string PasswordHash { get; set; } = string.Empty;
        public UserRole Role { get; set; }
        
        public string PhoneNumber { get; set; } = string.Empty;
        public string ReferralCode { get; set; } = string.Empty;
        public Guid? ReferredByUserId { get; set; }
        public User? ReferredByUser { get; set; }
        
        public string DeviceFcmToken { get; set; } = string.Empty;
        public bool IsActive { get; set; } = true;
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    }

    public class SuperAdmin : User
    {
        public string Name { get; set; } = string.Empty;
    }

    public class Merchant : User
    {
        public string StoreName { get; set; } = string.Empty;
        public decimal MinimumOrderValueIQD { get; set; }
        public string LogoUrl { get; set; } = string.Empty;
        public string BannerUrl { get; set; } = string.Empty;
        public string WhatsAppNumber { get; set; } = string.Empty;
        public string CatalogSlug { get; set; } = string.Empty;
        public MerchantCatalogMode CatalogMode { get; set; } = MerchantCatalogMode.Private;
        public bool IsCatalogActive { get; set; } = true;
        
        public VerificationStatus VerificationStatus { get; set; } = VerificationStatus.Unverified;
        public DateTime? VerifiedAt { get; set; }
        public string VerificationDocUrl { get; set; } = string.Empty;
        
        public string City { get; set; } = "Basra";
        public List<int> DeliveryZones { get; set; } = new List<int>();

        public ICollection<Product> Products { get; set; } = new List<Product>();
    }

    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum MerchantCatalogMode
    {
        Private,
        Public,
        Hybrid
    }

    public class Retailer : User
    {
        public string StoreName { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string City { get; set; } = "Basra";
        
        public int? NeighborhoodZoneId { get; set; }
        public DeliveryZone? NeighborhoodZone { get; set; }
        
        public int ReputationScore { get; set; } = 60;
        public int TotalOrdersCompleted { get; set; } = 0;
        public int DisputeCount { get; set; } = 0;
        public decimal OnTimePaymentRate { get; set; } = 1.0m;
        
        public VerificationStatus VerificationStatus { get; set; } = VerificationStatus.Unverified;
        public bool IsVerified { get; set; } = false;
    }
}
