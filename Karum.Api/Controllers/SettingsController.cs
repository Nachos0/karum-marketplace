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
    }

    public class ExchangeRateDto
    {
        public decimal Rate { get; set; }
    }
}
