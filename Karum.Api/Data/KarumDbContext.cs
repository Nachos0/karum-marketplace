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
        public DbSet<ProductPriceTier> ProductPriceTiers { get; set; }
        public DbSet<SystemSetting> SystemSettings { get; set; }
        public DbSet<Order> Orders { get; set; }
        public DbSet<OrderItem> OrderItems { get; set; }
        public DbSet<OtpCode> OtpCodes { get; set; }
        public DbSet<DeliveryZone> DeliveryZones { get; set; }
        public DbSet<RetailerCredit> RetailerCredits { get; set; }
        public DbSet<CreditTransaction> CreditTransactions { get; set; }
        public DbSet<RepaymentSchedule> RepaymentSchedules { get; set; }
        public DbSet<Wallet> Wallets { get; set; }
        public DbSet<WalletTransaction> WalletTransactions { get; set; }
        public DbSet<ReferralReward> ReferralRewards { get; set; }
        public DbSet<Favorite> Favorites { get; set; }
        public DbSet<SavedList> SavedLists { get; set; }
        public DbSet<SavedListItem> SavedListItems { get; set; }
        public DbSet<Promotion> Promotions { get; set; }
        public DbSet<Dispute> Disputes { get; set; }
        public DbSet<Notification> Notifications { get; set; }
        public DbSet<ExchangeRate> ExchangeRates { get; set; }
        public DbSet<RetailerProductHistory> RetailerProductHistories { get; set; }
        public DbSet<ErrorLog> ErrorLogs { get; set; }
        public DbSet<RetailerPoints> RetailerPoints { get; set; }
        public DbSet<PointsTransaction> PointsTransactions { get; set; }
        public DbSet<RetailerAddress> RetailerAddresses { get; set; }
        public DbSet<SupportTicket> SupportTickets { get; set; }
        public DbSet<SupportTicketMessage> SupportTicketMessages { get; set; }
        public DbSet<SupportMacro> SupportMacros { get; set; }
        public DbSet<SupportActionLog> SupportActionLogs { get; set; }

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

            modelBuilder.Entity<Order>()
                .HasIndex(o => o.OrderNumber)
                .IsUnique()
                .HasFilter("\"OrderNumber\" <> ''");

            modelBuilder.Entity<Order>()
                .HasIndex(o => new { o.MerchantId, o.Source, o.CreatedAt });

            modelBuilder.Entity<Merchant>()
                .HasIndex(m => m.CatalogSlug)
                .IsUnique()
                .HasFilter("\"CatalogSlug\" <> ''");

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

            modelBuilder.Entity<RetailerCredit>()
                .HasOne(rc => rc.Retailer)
                .WithOne()
                .HasForeignKey<RetailerCredit>(rc => rc.RetailerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<Wallet>()
                .HasOne(w => w.User)
                .WithOne()
                .HasForeignKey<Wallet>(w => w.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<ReferralReward>()
                .HasOne(rr => rr.Referrer)
                .WithMany()
                .HasForeignKey(rr => rr.ReferrerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<ReferralReward>()
                .HasOne(rr => rr.Referred)
                .WithMany()
                .HasForeignKey(rr => rr.ReferredId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<Dispute>()
                .HasOne(d => d.RaisedByUser)
                .WithMany()
                .HasForeignKey(d => d.RaisedByUserId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<Dispute>()
                .HasOne(d => d.ResolvedByAdmin)
                .WithMany()
                .HasForeignKey(d => d.ResolvedByAdminId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<ExchangeRate>()
                .Property(e => e.USDtoIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<ProductPriceTier>()
                .Property(t => t.PriceIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<Product>()
                .Property(p => p.AverageDailySales)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<Product>()
                .Property(p => p.BasePriceIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<RetailerCredit>()
                .Property(r => r.CreditLimitIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<RetailerCredit>()
                .Property(r => r.UsedCreditIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<CreditTransaction>()
                .Property(c => c.AmountIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<CreditTransaction>()
                .Property(c => c.BalanceAfterIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<RepaymentSchedule>()
                .Property(r => r.AmountIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<Wallet>()
                .Property(w => w.BalanceIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<WalletTransaction>()
                .Property(w => w.AmountIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<WalletTransaction>()
                .Property(w => w.BalanceAfterIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<ReferralReward>()
                .Property(r => r.RewardAmountIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<Promotion>()
                .Property(p => p.DiscountValue)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<Order>()
                .Property(o => o.TotalAmountIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<OrderItem>()
                .Property(oi => oi.UnitPriceIQD)
                .HasColumnType("decimal(18,2)");
                
            modelBuilder.Entity<OrderItem>()
                .Property(oi => oi.SubtotalIQD)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Retailer>()
                .Property(r => r.OnTimePaymentRate)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<RetailerCredit>()
                .Property(r => r.AvailableCreditIQD)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<Favorite>()
                .HasIndex(f => new { f.RetailerId, f.ProductId })
                .IsUnique();

            modelBuilder.Entity<ExchangeRate>()
                .HasOne(e => e.SetByAdmin)
                .WithMany()
                .HasForeignKey(e => e.SetByAdminId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<RetailerProductHistory>()
                .HasIndex(h => new { h.RetailerId, h.ProductId })
                .IsUnique();

            modelBuilder.Entity<RetailerProductHistory>()
                .Property(h => h.AverageOrderIntervalDays)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<RetailerProductHistory>()
                .Property(h => h.AverageQuantity)
                .HasColumnType("decimal(18,2)");

            modelBuilder.Entity<RetailerProductHistory>()
                .HasOne(h => h.Retailer)
                .WithMany()
                .HasForeignKey(h => h.RetailerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<RetailerProductHistory>()
                .HasOne(h => h.Product)
                .WithMany()
                .HasForeignKey(h => h.ProductId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<RetailerPoints>()
                .HasOne(rp => rp.Retailer)
                .WithOne()
                .HasForeignKey<RetailerPoints>(rp => rp.RetailerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<PointsTransaction>()
                .HasOne(pt => pt.Retailer)
                .WithMany()
                .HasForeignKey(pt => pt.RetailerId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<PointsTransaction>()
                .HasOne(pt => pt.Order)
                .WithMany()
                .HasForeignKey(pt => pt.OrderId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<RetailerAddress>()
                .HasOne(a => a.Retailer)
                .WithMany()
                .HasForeignKey(a => a.RetailerId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<RetailerAddress>()
                .HasIndex(a => new { a.RetailerId, a.IsDefault });

            modelBuilder.Entity<SupportTicket>()
                .HasOne(t => t.Retailer)
                .WithMany()
                .HasForeignKey(t => t.RetailerId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<SupportTicket>()
                .HasOne(t => t.Order)
                .WithMany()
                .HasForeignKey(t => t.OrderId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<SupportTicket>()
                .HasOne(t => t.AssignedToAdmin)
                .WithMany()
                .HasForeignKey(t => t.AssignedToAdminId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<SupportTicket>()
                .HasIndex(t => new { t.Status, t.AssignedToAdminId, t.UpdatedAt });

            modelBuilder.Entity<SupportTicketMessage>()
                .HasOne(m => m.Ticket)
                .WithMany(t => t.Messages)
                .HasForeignKey(m => m.TicketId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<SupportTicketMessage>()
                .HasOne(m => m.SenderUser)
                .WithMany()
                .HasForeignKey(m => m.SenderUserId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<SupportMacro>()
                .HasIndex(m => new { m.IsActive, m.SortOrder });

            modelBuilder.Entity<SupportActionLog>()
                .HasIndex(l => new { l.Timestamp, l.Action });
        }
    }
}
