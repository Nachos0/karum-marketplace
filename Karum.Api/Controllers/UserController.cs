using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using System.Security.Claims;
using Karum.Api.Data;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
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
            var sw = Stopwatch.StartNew();
            try
            {
                var wallet = await _context.Wallets
                    .FirstOrDefaultAsync(w => w.UserId == userId);
                if (!CanAccessUser(userId)) return Forbid();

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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("{userId}/notifications")]
        public async Task<IActionResult> GetNotifications(Guid userId)
        {
            var sw = Stopwatch.StartNew();
            try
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPatch("{userId}/notifications/{notificationId}/read")]
        public async Task<IActionResult> MarkNotificationRead(Guid userId, int notificationId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var notification = await _context.Notifications.FirstOrDefaultAsync(n => n.Id == notificationId && n.UserId == userId);
                if (!CanAccessUser(userId)) return Forbid();
                if (notification != null)
                {
                    notification.IsRead = true;
                    await _context.SaveChangesAsync();
                }
                return Ok();
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("{userId}/referrals")]
        public async Task<IActionResult> GetReferrals(Guid userId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var user = await _context.Users.FindAsync(userId);
                if (!CanAccessUser(userId)) return Forbid();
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private bool CanAccessUser(Guid userId)
        {
            var subject = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            var role = User.FindFirstValue("role");
            if (string.Equals(role, "SuperAdmin", StringComparison.OrdinalIgnoreCase))
                return true;
            return Guid.TryParse(subject, out var currentUserId) && currentUserId == userId;
        }
    }
}
