using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using System.Threading.Tasks;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class SettingsController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public SettingsController(KarumDbContext context) { _context = context; }

        // GET /api/settings/exchange-rate
        [HttpGet("exchange-rate")]
        public async Task<IActionResult> GetExchangeRate()
        {
            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
            {
                // Auto-create default if none exists
                setting = new SystemSetting { CurrentExchangeRate = 1320m };
                _context.SystemSettings.Add(setting);
                await _context.SaveChangesAsync();
            }
            return Ok(new { rate = setting.CurrentExchangeRate, lastUpdated = setting.LastUpdated });
        }

        // PUT /api/settings/exchange-rate
        [HttpPut("exchange-rate")]
        public async Task<IActionResult> UpdateExchangeRate([FromBody] ExchangeRateDto request)
        {
            if (request.Rate <= 0) return BadRequest("Rate must be positive.");

            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
            {
                setting = new SystemSetting { CurrentExchangeRate = request.Rate };
                _context.SystemSettings.Add(setting);
            }
            else
            {
                setting.CurrentExchangeRate = request.Rate;
                setting.LastUpdated = System.DateTime.UtcNow;
            }
            await _context.SaveChangesAsync();
            return Ok(new { rate = setting.CurrentExchangeRate, lastUpdated = setting.LastUpdated });
        }

        // GET /api/settings/platform
        [HttpGet("platform")]
        public async Task<IActionResult> GetPlatformSettings()
        {
            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
                return Ok(new { commissionRate = 2m, minOrderIQD = 50000m, maintenanceMode = false });

            return Ok(new
            {
                commissionRate = setting.CommissionRate * 100, // stored as 0.02, return as 2 (%)
                minOrderIQD = setting.MinOrderIQD,
                maintenanceMode = setting.MaintenanceMode
            });
        }

        // PUT /api/settings/platform
        [HttpPut("platform")]
        public async Task<IActionResult> UpdatePlatformSettings([FromBody] PlatformSettingsDto request)
        {
            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
            {
                setting = new SystemSetting();
                _context.SystemSettings.Add(setting);
            }
            setting.CommissionRate = request.CommissionRate / 100m; // store as decimal (0.02)
            setting.MinOrderIQD = request.MinOrderIQD;
            setting.LastUpdated = System.DateTime.UtcNow;
            await _context.SaveChangesAsync();
            return Ok(new { success = true, message = "تم حفظ الإعدادات" });
        }

        // PUT /api/settings/maintenance
        [HttpPut("maintenance")]
        public async Task<IActionResult> SetMaintenance([FromBody] MaintenanceDto request)
        {
            var setting = await _context.SystemSettings.FirstOrDefaultAsync();
            if (setting == null)
            {
                setting = new SystemSetting { MaintenanceMode = request.Enabled };
                _context.SystemSettings.Add(setting);
            }
            else
            {
                setting.MaintenanceMode = request.Enabled;
            }
            await _context.SaveChangesAsync();
            return Ok(new { success = true, maintenanceMode = setting.MaintenanceMode });
        }
    }

    public class ExchangeRateDto
    {
        public decimal Rate { get; set; }
    }

    public class PlatformSettingsDto
    {
        public decimal CommissionRate { get; set; } = 2m;
        public decimal MinOrderIQD { get; set; } = 50000m;
    }

    public class MaintenanceDto
    {
        public bool Enabled { get; set; }
    }
}
