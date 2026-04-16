using System;
using System.Collections.Generic;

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

        public ICollection<Product> Products { get; set; } = new List<Product>();
    }

    public class Retailer : User
    {
        public string StoreName { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string PhoneNumber { get; set; } = string.Empty;
        public bool IsVerified { get; set; } = false;
    }

    public class SystemSetting
    {
        public int Id { get; set; }
        public decimal CurrentExchangeRate { get; set; }
        public DateTime LastUpdated { get; set; } = DateTime.UtcNow;
    }

    public class Product
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid MerchantId { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public decimal BasePriceUSD { get; set; }
        public int StockQuantity { get; set; }
        public string? ImageUrl { get; set; }
        public bool IsActive { get; set; } = true;

        public Merchant? Merchant { get; set; }
    }

    public enum OrderStatus
    {
        Pending,
        Processing,
        Completed,
        Cancelled
    }

    public class Order
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid RetailerId { get; set; }
        public Guid MerchantId { get; set; }
        public DateTime OrderDate { get; set; } = DateTime.UtcNow;
        public OrderStatus Status { get; set; } = OrderStatus.Pending;

        public decimal ExchangeRateAtCheckout { get; set; }
        public decimal FinalTotalIQD { get; set; }

        public Retailer? Retailer { get; set; }
        public Merchant? Merchant { get; set; }
        public ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();
    }

    public class OrderItem
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid OrderId { get; set; }
        public Guid ProductId { get; set; }
        public int RequestedQuantity { get; set; }
        public int FulfilledQuantity { get; set; }
        public decimal LockedPriceUSD { get; set; }

        public Order? Order { get; set; }
        public Product? Product { get; set; }
    }
}
