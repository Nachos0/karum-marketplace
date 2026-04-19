using System;

namespace Karum.Api.Models
{
    public enum UserRole
    {
        SuperAdmin,
        Merchant,
        Retailer
    }

    public abstract class User
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public string Email { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string PhotoUrl { get; set; } = string.Empty;
        public string PasswordHash { get; set; } = string.Empty;
        public UserRole Role { get; set; }
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }

    public class SuperAdmin : User
    {
        public string Name { get; set; } = string.Empty;
    }

    public class Merchant : User
    {
        public string BusinessName { get; set; } = string.Empty;
        public decimal MinimumOrderValueIQD { get; set; }
        public bool IsActive { get; set; } = true;
        public string LogoUrl { get; set; } = string.Empty;
        public string BannerUrl { get; set; } = string.Empty;
        public string PhoneNumber { get; set; } = string.Empty;

        public System.Collections.Generic.ICollection<Product> Products { get; set; } = new System.Collections.Generic.List<Product>();
    }

    public class Retailer : User
    {
        public string StoreName { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string PhoneNumber { get; set; } = string.Empty;
        public bool IsVerified { get; set; } = false;
    }
}
