using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using Karum.Api.Data;
using System;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class UserController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public UserController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet("{userId}/wallet")]
        public async Task<IActionResult> GetWallet(Guid userId)
        {
            var wallet = await _context.Wallets
                .FirstOrDefaultAsync(w => w.UserId == userId);

            if (wallet == null) return NotFound("Wallet not initialized.");

            var transactions = await _context.WalletTransactions
                .Where(t => t.WalletId == wallet.Id)
                .OrderByDescending(t => t.CreatedAt)
                .Take(20)
                .ToListAsync();

            return Ok(new
            {
                BalanceIQD = wallet.BalanceIQD,
                Transactions = transactions
            });
        }

        [HttpGet("{userId}/notifications")]
        public async Task<IActionResult> GetNotifications(Guid userId)
        {
            var notifications = await _context.Notifications
                .Where(n => n.UserId == userId)
                .OrderByDescending(n => n.CreatedAt)
                .Take(50)
                .ToListAsync();

            var unreadCount = notifications.Count(n => !n.IsRead);

            return Ok(new
            {
                UnreadCount = unreadCount,
                Notifications = notifications
            });
        }

        [HttpPatch("{userId}/notifications/{notificationId}/read")]
        public async Task<IActionResult> MarkNotificationRead(Guid userId, int notificationId)
        {
            var notification = await _context.Notifications.FirstOrDefaultAsync(n => n.Id == notificationId && n.UserId == userId);
            if (notification != null)
            {
                notification.IsRead = true;
                await _context.SaveChangesAsync();
            }
            return Ok();
        }

        [HttpGet("{userId}/referrals")]
        public async Task<IActionResult> GetReferrals(Guid userId)
        {
            var user = await _context.Users.FindAsync(userId);
            if (user == null) return NotFound();

            var rewards = await _context.ReferralRewards
                .Include(r => r.Referred)
                .Where(r => r.ReferrerId == userId)
                .OrderByDescending(r => r.CreatedAt)
                .ToListAsync();

            return Ok(new
            {
                ReferralCode = user.ReferralCode,
                Rewards = rewards.Select(r => new
                {
                    r.Id,
                    ReferredUser = r.Referred?.FullName ?? "مستخدم جديد",
                    r.RewardAmountIQD,
                    Status = r.Status.ToString(),
                    r.CreatedAt
                })
            });
        }
    }
}
