using System;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace Karum.Api.Services
{
    public class AdminService : IAdminService
    {
        private readonly KarumDbContext _context;

        public AdminService(KarumDbContext context)
        {
            _context = context;
        }

        public async Task UpdateExchangeRateAsync(decimal newRate)
        {
            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
            {
                setting = new SystemSetting { CurrentExchangeRate = newRate, LastUpdated = DateTime.UtcNow };
                _context.SystemSettings.Add(setting);
            }
            else
            {
                setting.CurrentExchangeRate = newRate;
                setting.LastUpdated = DateTime.UtcNow;
            }
            await _context.SaveChangesAsync();
        }

        public async Task ToggleUserVerificationAsync(Guid userId, bool isVerified)
        {
            var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user != null && user is Retailer retailer)
            {
                retailer.IsVerified = isVerified;
                await _context.SaveChangesAsync();
            }
        }
    }
}
