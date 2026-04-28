using Karum.Api.Models;

namespace Karum.Api.Services
{
    public interface IErrorLogService
    {
        Task SaveErrorAsync(HttpContext ctx, Exception ex, long durationMs);
        Task<List<ErrorLog>> GetRecentErrorsAsync(int count = 50);
        Task<ErrorLog?> GetErrorByIdAsync(int id);
        Task ClearAllAsync();
    }
}
