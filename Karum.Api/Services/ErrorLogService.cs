using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Karum.Api.Services
{
    public class ErrorLogService : IErrorLogService
    {
        private readonly KarumDbContext _context;

        public ErrorLogService(KarumDbContext context)
        {
            _context = context;
        }

        public async Task SaveErrorAsync(HttpContext ctx, Exception ex, long durationMs)
        {
            var userId = ctx.User?.FindFirstValue("sub")
                      ?? ctx.User?.FindFirstValue(ClaimTypes.NameIdentifier);

            string? requestBody = null;
            if (ctx.Request.Body.CanSeek)
            {
                ctx.Request.Body.Seek(0, SeekOrigin.Begin);
                using var reader = new StreamReader(ctx.Request.Body, leaveOpen: true);
                requestBody = await reader.ReadToEndAsync();
                ctx.Request.Body.Seek(0, SeekOrigin.Begin);
            }

            var log = new ErrorLog
            {
                Timestamp = DateTime.UtcNow,
                Method = ctx.Request.Method,
                Endpoint = ctx.Request.Path.ToString(),
                RequestBody = string.IsNullOrWhiteSpace(requestBody) ? null : requestBody,
                ExceptionMessage = ex.Message,
                ExceptionType = ex.GetType().Name,
                StackTrace = ex.StackTrace ?? string.Empty,
                InnerException = ex.InnerException?.Message,
                UserId = userId,
                DurationMs = durationMs
            };

            _context.ErrorLogs.Add(log);
            await _context.SaveChangesAsync();
        }

        public async Task<List<ErrorLog>> GetRecentErrorsAsync(int count = 50)
        {
            return await _context.ErrorLogs
                .OrderByDescending(e => e.Timestamp)
                .Take(count)
                .ToListAsync();
        }

        public async Task<ErrorLog?> GetErrorByIdAsync(int id)
        {
            return await _context.ErrorLogs.FindAsync(id);
        }

        public async Task ClearAllAsync()
        {
            await _context.ErrorLogs.ExecuteDeleteAsync();
        }
    }
}
