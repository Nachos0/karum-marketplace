using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Karum.Api.Services
{
    public class CreditMonitoringService : BackgroundService
    {
        private readonly ILogger<CreditMonitoringService> _logger;
        private readonly IServiceProvider _serviceProvider;
        private readonly TimeSpan _checkInterval = TimeSpan.FromHours(24);

        public CreditMonitoringService(ILogger<CreditMonitoringService> logger, IServiceProvider serviceProvider)
        {
            _logger = logger;
            _serviceProvider = serviceProvider;
        }

        protected override async Task ExecuteAsync(CancellationToken stoppingToken)
        {
            _logger.LogInformation("Credit Monitoring Service is starting.");

            while (!stoppingToken.IsCancellationRequested)
            {
                try
                {
                    _logger.LogInformation("Credit Monitoring Service executing daily check at: {time}", DateTimeOffset.Now);
                    await CheckForOverdueRepaymentsAsync(stoppingToken);
                }
                catch (Exception ex)
                {
                    _logger.LogError(ex, "Error occurred executing Credit Monitoring check.");
                }

                // Delay until next day (or specified interval)
                await Task.Delay(_checkInterval, stoppingToken);
            }

            _logger.LogInformation("Credit Monitoring Service is stopping.");
        }

        private async Task CheckForOverdueRepaymentsAsync(CancellationToken stoppingToken)
        {
            using var scope = _serviceProvider.CreateScope();
            var dbContext = scope.ServiceProvider.GetRequiredService<KarumDbContext>();
            var notificationService = scope.ServiceProvider.GetRequiredService<INotificationDeliveryService>();

            var now = DateTime.UtcNow;

            // 1. Find newly overdue schedules (DueDate passed, currently Pending)
            var newOverdues = await dbContext.Set<RepaymentSchedule>()
                .Include(r => r.Retailer)
                .Where(r => r.Status == RepaymentStatus.Pending && r.DueDate < now)
                .ToListAsync(stoppingToken);

            foreach (var schedule in newOverdues)
            {
                schedule.Status = RepaymentStatus.Overdue;
                _logger.LogInformation($"Marking RepaymentSchedule {schedule.Id} as Overdue for Retailer {schedule.RetailerId}");

                // Penalize Retailer
                if (schedule.Retailer != null)
                {
                    schedule.Retailer.ReputationScore = Math.Max(0, schedule.Retailer.ReputationScore - 5);
                    
                    // Send FCM Notification
                    var msg = $"تنبيه: لقد تأخرت في سداد دفعة ائتمان الطلب. لقد تم خصم 5 نقاط من سجلك الائتماني.";
                    await notificationService.SendNotificationAsync(
                        schedule.Retailer.Id,
                        "دفعة متأخرة الدفع",
                        msg,
                        NotificationType.RepaymentDue,
                        schedule.OrderId.ToString() 
                    );
                }
            }

            // 2. Find upcoming deadlines (Warning at T-3 days)
            var warningThreshold = now.AddDays(3);
            var upcomingWarnings = await dbContext.Set<RepaymentSchedule>()
                .Include(r => r.Retailer)
                .Where(r => r.Status == RepaymentStatus.Pending && 
                            r.DueDate > now && 
                            r.DueDate <= warningThreshold)
                .ToListAsync(stoppingToken);

            // In a real scenario, you'd want a field like 'WarningSent' to avoid spamming the user every day during the T-3 window.
            foreach (var schedule in upcomingWarnings)
            {
                if (schedule.Retailer != null)
                {
                    // Avoid spamming if DueDate is exactly more than 2 days away (so it sends once strictly around T-3)
                    if ((schedule.DueDate - now).TotalDays >= 2.0 && (schedule.DueDate - now).TotalDays <= 3.0)
                    {
                        var msg = $"تذكير: لديك دفعة مستحقة خلال 3 أيام بمبلغ {schedule.AmountIQD} دينار.";
                        await notificationService.SendNotificationAsync(
                            schedule.Retailer.Id,
                            "تذكير بالدفع",
                            msg,
                            NotificationType.RepaymentDue,
                            schedule.OrderId.ToString()
                        );
                    }
                }
            }

            await dbContext.SaveChangesAsync(stoppingToken);
        }
    }
}
