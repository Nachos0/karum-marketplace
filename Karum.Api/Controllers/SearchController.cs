using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using Karum.Api.Data;
using Karum.Api.Services;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class SearchController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public SearchController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<IActionResult> MultiSearch([FromQuery] string q)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrWhiteSpace(q))
                    return BadRequest("Query parameter 'q' is required.");

                var searchStr = $"%{q}%";

                var products = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.StockQuantity > 0 &&
                                (EF.Functions.ILike(p.NameAr, searchStr) ||
                                 EF.Functions.ILike(p.NameEn, searchStr) ||
                                 EF.Functions.ILike(p.Category, searchStr)))
                    .OrderByDescending(p => p.IsFeatured)
                    .Take(30)
                    .ToListAsync();

                var merchants = await _context.Merchants
                    .Where(m => m.IsActive && EF.Functions.ILike(m.StoreName, searchStr))
                    .Take(10)
                    .ToListAsync();

                return Ok(new
                {
                    products = products.Select(p => new
                    {
                        p.Id,
                        p.NameAr,
                        p.NameEn,
                        p.ImageUrl,
                        p.Category,
                        p.BasePriceIQD,
                        p.BasePriceUSD,
                        p.MerchantId,
                        MerchantName = p.Merchant != null ? p.Merchant.StoreName : "",
                        Unit = p.Unit.ToString(),
                        p.StockQuantity,
                        p.MinOrderQuantity,
                        p.IsFeatured,
                        p.IsActive,
                        PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD })
                    }),
                    merchants = merchants.Select(m => new
                    {
                        m.Id,
                        m.StoreName,
                        m.LogoUrl,
                        m.BannerUrl,
                        m.City,
                        m.MinimumOrderValueIQD,
                        VerificationStatus = m.VerificationStatus.ToString()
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
    }
}
