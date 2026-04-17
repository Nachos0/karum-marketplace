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
        public DbSet<Product> Products { get; set; }
        public DbSet<SystemSetting> SystemSettings { get; set; }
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
            // SEED DATA
            var m1Id = Guid.Parse("00000000-0000-0000-0000-000000000001");
            var m2Id = Guid.Parse("00000000-0000-0000-0000-000000000002");
            var r1Id = Guid.Parse("00000000-0000-0000-0000-000000000003");

            var defaultDate = new DateTime(2025, 1, 1, 0, 0, 0, DateTimeKind.Utc);

            modelBuilder.Entity<Merchant>().HasData(
                new Merchant { Id = m1Id, Email = "merchant1@karum.iq", PasswordHash = "hash", Role = UserRole.Merchant, BusinessName = "شركة الأغذية الوطنية", MinimumOrderValueIQD = 50000, IsActive = true, CreatedAt = defaultDate },
                new Merchant { Id = m2Id, Email = "merchant2@karum.iq", PasswordHash = "hash", Role = UserRole.Merchant, BusinessName = "مخازن المنظفات الكبرى", MinimumOrderValueIQD = 50000, IsActive = true, CreatedAt = defaultDate }
            );

            modelBuilder.Entity<Retailer>().HasData(
                new Retailer { Id = r1Id, Email = "retailer1@karum.iq", PasswordHash = "hash", Role = UserRole.Retailer, StoreName = "أسواق مصطفى", IsVerified = true, CreatedAt = defaultDate }
            );

            modelBuilder.Entity<Product>().HasData(
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000101"), MerchantId = m1Id, Name = "أرز السفير 50 كغم", BasePriceUSD = 16.80m, StockQuantity = 100, IsActive = true },
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000102"), MerchantId = m1Id, Name = "زيت التونسا كارتون", BasePriceUSD = 22.50m, StockQuantity = 100, IsActive = true },
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000103"), MerchantId = m1Id, Name = "سكر الأسرة 10 كغم", BasePriceUSD = 8.00m, StockQuantity = 100, IsActive = true },
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000201"), MerchantId = m2Id, Name = "مسحوق غسيل بونكس", BasePriceUSD = 12.00m, StockQuantity = 100, IsActive = true },
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000202"), MerchantId = m2Id, Name = "قاصر زاهي", BasePriceUSD = 5.50m, StockQuantity = 100, IsActive = true },
                new Product { Id = Guid.Parse("00000000-0000-0000-0000-000000000203"), MerchantId = m2Id, Name = "شامبو بانتين درزن", BasePriceUSD = 19.99m, StockQuantity = 100, IsActive = true }
            );
        }
    }
}
