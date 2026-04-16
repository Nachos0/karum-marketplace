#!/bin/bash

# 1. Initialize a new ASP.NET Core Web API project
dotnet new webapi -n Karum.Api

# Navigate to project directory
cd Karum.Api

# 2. Add necessary EF Core packages for PostgreSQL
dotnet add package Npgsql.EntityFrameworkCore.PostgreSQL
dotnet add package Microsoft.EntityFrameworkCore.Design

# 3. Create directories
mkdir -p Models
mkdir -p Data
mkdir -p Controllers

# 4. Generate C# Entity models using cat
cat << 'EOF' > Models/Entities.cs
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
EOF

# 5. Generate DbContext using cat
cat << 'EOF' > Data/KarumDbContext.cs
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace Karum.Api.Data
{
    public class KarumDbContext : DbContext
    {
        public KarumDbContext(DbContextOptions<KarumDbContext> options) : base(options)
        {
        }

        public DbSet<User> Users { get; set; }
        public DbSet<SuperAdmin> SuperAdmins { get; set; }
        public DbSet<Merchant> Merchants { get; set; }
        public DbSet<Retailer> Retailers { get; set; }
        public DbSet<SystemSetting> SystemSettings { get; set; }
        public DbSet<Product> Products { get; set; }
        public DbSet<Order> Orders { get; set; }
        public DbSet<OrderItem> OrderItems { get; set; }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            modelBuilder.Entity<User>()
                .HasDiscriminator<UserRole>("Role")
                .HasValue<SuperAdmin>(UserRole.SuperAdmin)
                .HasValue<Merchant>(UserRole.Merchant)
                .HasValue<Retailer>(UserRole.Retailer);

            modelBuilder.Entity<SystemSetting>()
                .Property(s => s.CurrentExchangeRate)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Product>()
                .Property(p => p.BasePriceUSD)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Product>()
                .HasOne(p => p.Merchant)
                .WithMany(m => m.Products)
                .HasForeignKey(p => p.MerchantId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<Order>()
                .Property(o => o.ExchangeRateAtCheckout)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Order>()
                .Property(o => o.FinalTotalIQD)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Order>()
                .HasOne(o => o.Retailer)
                .WithMany()
                .HasForeignKey(o => o.RetailerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<Order>()
                .HasOne(o => o.Merchant)
                .WithMany()
                .HasForeignKey(o => o.MerchantId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<OrderItem>()
                .Property(oi => oi.LockedPriceUSD)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<OrderItem>()
                .HasOne(oi => oi.Order)
                .WithMany(o => o.OrderItems)
                .HasForeignKey(oi => oi.OrderId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<OrderItem>()
                .HasOne(oi => oi.Product)
                .WithMany()
                .HasForeignKey(oi => oi.ProductId)
                .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
EOF

echo "Step 1 completed: ASP.NET Core project initialized, directories created, and EF EF Core models generated."
