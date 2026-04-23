using System;
using System.Threading.Tasks;
using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace Karum.Api.Services
{
    public interface INotificationDeliveryService
    {
        Task SendNotificationAsync(Guid userId, string title, string body, NotificationType type, string relatedEntityId = "");
    }

    public class NotificationDeliveryService : INotificationDeliveryService
    {
        private readonly KarumDbContext _dbContext;
        private readonly ILogger<NotificationDeliveryService> _logger;

        public NotificationDeliveryService(KarumDbContext dbContext, ILogger<NotificationDeliveryService> logger)
        {
            _dbContext = dbContext;
            _logger = logger;

            // Ensure Firebase app is initialized (usually done in Program.cs, but safe to check)
            if (FirebaseApp.DefaultInstance == null)
            {
                try
                {
                    // Attempt to initialize using default credentials (e.g. environment GOOGLE_APPLICATION_CREDENTIALS)
                    FirebaseApp.Create(new AppOptions
                    {
                        Credential = GoogleCredential.GetApplicationDefault()
                    });
                }
                catch (Exception ex)
                {
                    _logger.LogWarning($"FirebaseAdmin could not be initialized using default credentials: {ex.Message}");
                }
            }
        }

        public async Task SendNotificationAsync(Guid userId, string title, string body, NotificationType type, string relatedEntityId = "")
        {
            // 1. Log notification to DB
            var notification = new Karum.Api.Models.Notification
            {
                UserId = userId,
                Title = title,
                Body = body,
                Type = type,
                RelatedEntityId = relatedEntityId,
                CreatedAt = DateTime.UtcNow,
                IsRead = false
            };

            _dbContext.Notifications.Add(notification);
            await _dbContext.SaveChangesAsync();

            // 2. Locate User's FCM Token
            var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user == null || string.IsNullOrWhiteSpace(user.DeviceFcmToken))
            {
                _logger.LogInformation($"User {userId} has no FCM token. Notification saved to DB only.");
                return;
            }

            // 3. Dispatch via FCM
            if (FirebaseApp.DefaultInstance != null)
            {
                try
                {
                    var messagePayload = new Message()
                    {
                        Token = user.DeviceFcmToken,
                        Notification = new FirebaseAdmin.Messaging.Notification
                        {
                            Title = title,
                            Body = body
                        },
                        Data = new System.Collections.Generic.Dictionary<string, string>
                        {
                            { "type", type.ToString() },
                            { "relatedEntityId", relatedEntityId }
                        }
                    };

                    string response = await FirebaseMessaging.DefaultInstance.SendAsync(messagePayload);
                    _logger.LogInformation($"Successfully sent FCM message: {response}");
                }
                catch (Exception ex)
                {
                    _logger.LogError($"Error sending FCM message: {ex.Message}");
                }
            }
            else
            {
                _logger.LogWarning($"FirebaseApp not initialized. Skipping push to FCM token {user.DeviceFcmToken} for user {userId}.");
            }
        }
    }
}
