using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using Karum.Api.Data;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;
using System.Security.Claims;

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
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> MultiSearch([FromQuery] string q)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrWhiteSpace(q))
                    return BadRequest("Query parameter 'q' is required.");

                var searchStr = $"%{q}%";
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { products = Array.Empty<object>(), merchants = Array.Empty<object>(), needsLocationSetup = true });

                var products = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.StockQuantity > 0 &&
                                p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value) &&
                                (EF.Functions.ILike(p.NameAr, searchStr) ||
                                 EF.Functions.ILike(p.NameEn, searchStr) ||
                                 EF.Functions.ILike(p.Category, searchStr)))
                    .OrderByDescending(p => p.IsFeatured)
                    .Take(30)
                    .ToListAsync();

                var merchants = await _context.Merchants
                    .Where(m => m.IsActive && m.DeliveryZones.Contains(retailerZoneId.Value) && EF.Functions.ILike(m.StoreName, searchStr))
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

        [HttpGet("trending")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> Trending([FromQuery] int limit = 8)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (limit <= 0) limit = 8;
                if (limit > 20) limit = 20;

                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { success = true, data = Array.Empty<string>() });

                var since = DateTime.UtcNow.AddDays(-30);

                var topOrdered = await _context.OrderItems
                    .Include(oi => oi.Order)
                    .Include(oi => oi.Product!).ThenInclude(p => p.Merchant)
                    .Where(oi =>
                        oi.Order != null &&
                        oi.Order.OrderDate >= since &&
                        oi.Order.Status != Models.OrderStatus.Cancelled &&
                        oi.Product != null &&
                        oi.Product.IsActive &&
                        oi.Product.StockQuantity > 0 &&
                        oi.Product.Merchant != null &&
                        oi.Product.Merchant.IsActive &&
                        oi.Product.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                    .GroupBy(oi => oi.Product!.NameAr)
                    .Select(g => new
                    {
                        term = g.Key,
                        qty = g.Sum(x => x.Quantity)
                    })
                    .OrderByDescending(x => x.qty)
                    .Take(limit)
                    .ToListAsync();

                var terms = topOrdered
                    .Select(x => x.term)
                    .Where(t => !string.IsNullOrWhiteSpace(t))
                    .Distinct()
                    .ToList();

                if (terms.Count < limit)
                {
                    var more = await _context.Products
                        .Include(p => p.Merchant)
                        .Where(p =>
                            p.IsActive &&
                            p.StockQuantity > 0 &&
                            p.Merchant != null &&
                            p.Merchant.IsActive &&
                            p.Merchant.DeliveryZones.Contains(retailerZoneId.Value) &&
                            !string.IsNullOrWhiteSpace(p.NameAr))
                        .OrderByDescending(p => p.IsFeatured)
                        .ThenByDescending(p => p.StockQuantity)
                        .Select(p => p.NameAr)
                        .Take(limit * 2)
                        .ToListAsync();

                    foreach (var name in more)
                    {
                        if (terms.Count >= limit) break;
                        if (!terms.Contains(name)) terms.Add(name);
                    }
                }

                return Ok(new { success = true, data = terms.Take(limit).ToList() });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private async Task<int?> GetRetailerZoneIdAsync()
        {
            var sub = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (!Guid.TryParse(sub, out var retailerId))
                return null;
            return await _context.Retailers
                .Where(r => r.Id == retailerId)
                .Select(r => r.NeighborhoodZoneId)
                .FirstOrDefaultAsync();
        }
    }
}
