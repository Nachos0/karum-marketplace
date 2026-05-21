using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using Karum.Api.Data;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/notifications")]
    [Authorize]
    public class NotificationsController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public NotificationsController(KarumDbContext context) { _context = context; }

        [HttpGet("me")]
        public async Task<IActionResult> GetMyNotifications([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var userId = GetCurrentUserId();
                if (userId == Guid.Empty) return Unauthorized();

                var total = await _context.Notifications.CountAsync(n => n.UserId == userId);

                var notifications = await _context.Notifications
                    .Where(n => n.UserId == userId)
                    .OrderByDescending(n => n.CreatedAt)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .Select(n => new
                    {
                        n.Id,
                        n.Title,
                        n.Body,
                        Type = n.Type.ToString(),
                        n.IsRead,
                        n.RelatedEntityId,
                        n.RelatedEntityType,
                        n.CreatedAt
                    })
                    .ToListAsync();

                var unreadCount = await _context.Notifications.CountAsync(n => n.UserId == userId && !n.IsRead);

                return Ok(new
                {
                    success = true,
                    data = notifications,
                    unreadCount,
                    pagination = new { page, pageSize, total }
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

        [HttpGet("me/count")]
        public async Task<IActionResult> GetUnreadCount()
        {
            try
            {
                var userId = GetCurrentUserId();
                if (userId == Guid.Empty) return Unauthorized();
                var unread = await _context.Notifications.CountAsync(n => n.UserId == userId && !n.IsRead);
                return Ok(new { success = true, data = new { unread } });
            }
            catch (Exception ex)
            {
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, 0);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpPost("me/read-all")]
        public async Task<IActionResult> MarkAllRead()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var userId = GetCurrentUserId();
                if (userId == Guid.Empty) return Unauthorized();

                await _context.Notifications
                    .Where(n => n.UserId == userId && !n.IsRead)
                    .ExecuteUpdateAsync(s => s.SetProperty(n => n.IsRead, true));

                return Ok(new { success = true, message = "تم تعليم كل الإشعارات كمقروءة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPatch("{id}/read")]
        public async Task<IActionResult> MarkRead(int id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var userId = GetCurrentUserId();
                if (userId == Guid.Empty) return Unauthorized();

                var notification = await _context.Notifications
                    .FirstOrDefaultAsync(n => n.Id == id && n.UserId == userId);
                if (notification == null) return NotFound();

                notification.IsRead = true;
                await _context.SaveChangesAsync();

                return Ok(new { success = true });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private Guid GetCurrentUserId()
        {
            var val = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            return Guid.TryParse(val, out var id) ? id : Guid.Empty;
        }
    }
}
