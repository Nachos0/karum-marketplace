using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Diagnostics;
using System;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    [Authorize(Roles = "SuperAdmin")]
    public class SettingsController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public SettingsController(KarumDbContext context) { _context = context; }

        [HttpGet("exchange-rate")]
        [AllowAnonymous]
        public async Task<IActionResult> GetExchangeRate()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var setting = await _context.SystemSettings.FirstOrDefaultAsync();
                if (setting == null)
                {
                    setting = new SystemSetting { CurrentExchangeRate = 1320m };
                    _context.SystemSettings.Add(setting);
                    await _context.SaveChangesAsync();
                }
                return Ok(new { rate = setting.CurrentExchangeRate, lastUpdated = setting.LastUpdated });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPut("exchange-rate")]
        public async Task<IActionResult> UpdateExchangeRate([FromBody] ExchangeRateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("platform")]
        public async Task<IActionResult> GetPlatformSettings()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var setting = await _context.SystemSettings.FirstOrDefaultAsync();
                if (setting == null)
                    return Ok(new { commissionRate = 2m, minOrderIQD = 50000m, maintenanceMode = false });

                return Ok(new
                {
                    commissionRate = setting.CommissionRate * 100,
                    minOrderIQD = setting.MinOrderIQD,
                    maintenanceMode = setting.MaintenanceMode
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

        [HttpPut("platform")]
        public async Task<IActionResult> UpdatePlatformSettings([FromBody] PlatformSettingsDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var setting = await _context.SystemSettings.FirstOrDefaultAsync();
                if (setting == null)
                {
                    setting = new SystemSetting();
                    _context.SystemSettings.Add(setting);
                }
                setting.CommissionRate = request.CommissionRate / 100m;
                setting.MinOrderIQD = request.MinOrderIQD;
                setting.LastUpdated = System.DateTime.UtcNow;
                await _context.SaveChangesAsync();
                return Ok(new { success = true, message = "تم حفظ الإعدادات" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPut("maintenance")]
        public async Task<IActionResult> SetMaintenance([FromBody] MaintenanceDto request)
        {
            var sw = Stopwatch.StartNew();
            try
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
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
