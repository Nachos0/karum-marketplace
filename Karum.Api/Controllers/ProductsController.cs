using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using System.Security.Claims;
using Karum.Api.Data;
using Karum.Api.Services;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ProductsController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public ProductsController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<IActionResult> GetProducts(
            [FromQuery] int page = 1,
            [FromQuery] int pageSize = 20,
            [FromQuery] string? category = null,
            [FromQuery] Guid? merchantId = null,
            [FromQuery] string? search = null,
            [FromQuery] decimal? minPrice = null,
            [FromQuery] decimal? maxPrice = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();

                var query = _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive);

                if (!string.IsNullOrEmpty(category))
                    query = query.Where(p => p.Category == category);

                if (merchantId.HasValue && merchantId.Value != Guid.Empty)
                    query = query.Where(p => p.MerchantId == merchantId.Value);

                if (!string.IsNullOrEmpty(search))
                {
                    var s = $"%{search}%";
                    query = query.Where(p => EF.Functions.ILike(p.NameAr, s) || EF.Functions.ILike(p.NameEn ?? "", s));
                }

                if (minPrice.HasValue)
                    query = query.Where(p => (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate) >= minPrice.Value);

                if (maxPrice.HasValue)
                    query = query.Where(p => (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate) <= maxPrice.Value);

                var totalCount = await query.CountAsync();

                var products = await query
                    .OrderByDescending(p => p.IsFeatured)
                    .ThenByDescending(p => p.CreatedAt)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var productIdList = products.Select(p => p.Id).ToList();
                var weekAgo = DateTime.UtcNow.AddDays(-7);
                var weeklyCounts = await _context.OrderItems
                    .Include(oi => oi.Order)
                    .Where(oi => productIdList.Contains(oi.ProductId) && oi.Order != null && oi.Order.OrderDate >= weekAgo)
                    .GroupBy(oi => oi.ProductId)
                    .Select(g => new { ProductId = g.Key, Count = g.Sum(oi => oi.Quantity) })
                    .ToListAsync();

                var weeklyCountDict = weeklyCounts.ToDictionary(x => x.ProductId, x => x.Count);

                var result = products.Select(p => new
                {
                    p.Id, p.NameAr, p.NameEn, p.Description, p.Category, p.SubCategory,
                    p.BasePriceUSD,
                    BasePriceIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate,
                    Unit = p.Unit.ToString(), p.ImageUrl, p.MerchantId,
                    MerchantName = p.Merchant?.StoreName ?? "",
                    MerchantLogoUrl = p.Merchant?.LogoUrl ?? "",
                    p.StockQuantity, p.MinOrderQuantity, p.IsFeatured,
                    IsNew = (DateTime.UtcNow - p.CreatedAt).TotalDays <= 14,
                    Discount = 0,
                    StockStatus = p.StockQuantity == 0 ? "نفدت الكمية" : p.StockQuantity <= p.ReorderPoint ? "كمية محدودة" : "متوفر",
                    PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD }).OrderBy(t => t.MinQuantity),
                    weeklyOrderCount = weeklyCountDict.GetValueOrDefault(p.Id, 0)
                });

                return Ok(new
                {
                    success = true,
                    data = result,
                    pagination = new { page, pageSize, total = totalCount }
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

        [HttpGet("categories")]
        public async Task<IActionResult> GetCategories()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                // Design palette per category — matches design system exactly
                var palette = new Dictionary<string, (string tint, string fg)>
                {
                    ["حبوب وأرز"]          = ("#F3E0D2", "#B85A2C"),
                    ["زيوت وسمن"]          = ("#E8EDD9", "#6B7C3C"),
                    ["معلبات"]             = ("#F1D6D3", "#A4221E"),
                    ["ألبان وأجبان"]       = ("#DDE7FA", "#1F5FCF"),
                    ["شاي وقهوة"]          = ("#E8D8C0", "#7A4A1A"),
                    ["سكر وملح"]           = ("#F4E4C8", "#A6691A"),
                    ["منظفات"]             = ("#DCEDE2", "#177348"),
                    ["مشروبات"]            = ("#FBEFE3", "#B85A2C"),
                    ["وجبات خفيفة"]        = ("#EFD9CB", "#6B3A1A"),
                    ["مستلزمات الأطفال"]  = ("#F1DDE8", "#A6286B"),
                    ["بهارات وتوابل"]      = ("#F4D9D3", "#9A2A1E"),
                    ["ورقيات"]             = ("#EBE4D2", "#7A6A45"),
                };

                var rawCats = await _context.Products
                    .Where(p => p.IsActive && p.Category != null && p.Category != "")
                    .GroupBy(p => p.Category)
                    .Select(g => new { nameAr = g.Key, count = g.Count() })
                    .OrderBy(g => g.nameAr)
                    .ToListAsync();

                var categories = rawCats.Select((c, i) =>
                {
                    var id = Math.Abs(c.nameAr.GetHashCode()).ToString("x8");
                    palette.TryGetValue(c.nameAr, out var colors);
                    var tint = colors.Item1 ?? "#F4E4C8";
                    var fg   = colors.Item2 ?? "#A6691A";
                    return new
                    {
                        id,
                        nameAr = c.nameAr,
                        tint,
                        fg,
                        count = c.count
                    };
                }).ToList();

                return Ok(new { success = true, data = categories });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpGet("{id}")]
        public async Task<IActionResult> GetProduct(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();

                var product = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .FirstOrDefaultAsync(p => p.Id == id);

                if (product == null)
                    return NotFound(new { success = false, message = "المنتج غير موجود" });

                object? lastOrder = null;
                var userIdStr = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
                if (Guid.TryParse(userIdStr, out var userId))
                {
                    var lastOrderItem = await _context.OrderItems
                        .Include(oi => oi.Order)
                        .Where(oi => oi.ProductId == id && oi.Order != null && oi.Order.RetailerId == userId)
                        .OrderByDescending(oi => oi.Order!.OrderDate)
                        .FirstOrDefaultAsync();

                    if (lastOrderItem != null)
                        lastOrder = new
                        {
                            orderId = lastOrderItem.OrderId,
                            date = lastOrderItem.Order!.OrderDate,
                            quantity = lastOrderItem.Quantity,
                            unitPriceIQD = lastOrderItem.UnitPriceIQD
                        };
                }

                var basePriceIQD = product.BasePriceIQD > 0 ? product.BasePriceIQD : product.BasePriceUSD * exchangeRate;
                string stockStatus = product.StockQuantity == 0 ? "نفدت الكمية"
                    : product.StockQuantity <= product.ReorderPoint ? "كمية محدودة"
                    : "متوفر";

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        product.Id,
                        product.NameAr,
                        product.NameEn,
                        product.Description,
                        product.Category,
                        product.SubCategory,
                        product.BasePriceUSD,
                        BasePriceIQD = basePriceIQD,
                        Unit = product.Unit.ToString(),
                        product.ImageUrl,
                        product.StockQuantity,
                        product.MinOrderQuantity,
                        product.ReorderPoint,
                        product.IsActive,
                        product.IsFeatured,
                        StockStatus = stockStatus,
                        PriceTiers = product.PriceTiers
                            .Select(t => new { t.MinQuantity, t.PriceIQD })
                            .OrderBy(t => t.MinQuantity),
                        Merchant = product.Merchant == null ? null : new
                        {
                            product.Merchant.Id,
                            product.Merchant.StoreName,
                            product.Merchant.LogoUrl,
                            product.Merchant.PhoneNumber,
                            product.Merchant.City,
                            VerificationStatus = product.Merchant.VerificationStatus.ToString()
                        },
                        lastOrder
                    }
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

        [HttpGet("new")]
        public async Task<IActionResult> GetNewProducts([FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();
                var cutoff = DateTime.UtcNow.AddDays(-30);
                var products = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.CreatedAt >= cutoff)
                    .OrderByDescending(p => p.CreatedAt)
                    .Take(pageSize)
                    .ToListAsync();

                // fallback: if no recent products, return latest
                if (!products.Any())
                {
                    products = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive)
                        .OrderByDescending(p => p.CreatedAt)
                        .Take(pageSize)
                        .ToListAsync();
                }

                var result = products.Select(p => MapProductSummary(p, exchangeRate));
                return Ok(new { success = true, data = result });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpGet("specials")]
        public async Task<IActionResult> GetSpecialProducts([FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();
                var weekAgo = DateTime.UtcNow.AddDays(-7);

                // Best sellers: most ordered in last 7 days
                var topProductIds = await _context.OrderItems
                    .Include(oi => oi.Order)
                    .Where(oi => oi.Order != null && oi.Order.OrderDate >= weekAgo)
                    .GroupBy(oi => oi.ProductId)
                    .OrderByDescending(g => g.Sum(oi => oi.Quantity))
                    .Select(g => g.Key)
                    .Take(pageSize)
                    .ToListAsync();

                List<Karum.Api.Models.Product> products;
                if (topProductIds.Any())
                {
                    products = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive && topProductIds.Contains(p.Id))
                        .ToListAsync();
                    products = products.OrderBy(p => topProductIds.IndexOf(p.Id)).ToList();
                }
                else
                {
                    // fallback: featured products
                    products = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive && p.IsFeatured)
                        .OrderByDescending(p => p.CreatedAt)
                        .Take(pageSize)
                        .ToListAsync();

                    if (!products.Any())
                    {
                        products = await _context.Products
                            .Include(p => p.Merchant)
                            .Include(p => p.PriceTiers)
                            .Where(p => p.IsActive)
                            .OrderByDescending(p => p.IsFeatured)
                            .ThenByDescending(p => p.CreatedAt)
                            .Take(pageSize)
                            .ToListAsync();
                    }
                }

                var result = products.Select(p => MapProductSummary(p, exchangeRate));
                return Ok(new { success = true, data = result });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        private async Task<decimal> GetExchangeRateAsync()
        {
            var rate = await _context.ExchangeRates
                .OrderByDescending(e => e.CreatedAt)
                .Select(e => (decimal?)e.USDtoIQD)
                .FirstOrDefaultAsync();
            return rate ?? 1310m;
        }

        private static object MapProductSummary(Karum.Api.Models.Product p, decimal exchangeRate)
        {
            var basePriceIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate;
            string stockStatus = p.StockQuantity == 0 ? "نفدت الكمية"
                : p.StockQuantity <= p.ReorderPoint ? "كمية محدودة"
                : "متوفر";

            return new
            {
                p.Id,
                p.NameAr,
                p.NameEn,
                p.Description,
                p.Category,
                p.SubCategory,
                p.BasePriceUSD,
                BasePriceIQD = basePriceIQD,
                Unit = p.Unit.ToString(),
                p.ImageUrl,
                p.MerchantId,
                MerchantName = p.Merchant?.StoreName ?? "",
                MerchantLogoUrl = p.Merchant?.LogoUrl ?? "",
                p.StockQuantity,
                p.MinOrderQuantity,
                p.IsFeatured,
                IsNew = (DateTime.UtcNow - p.CreatedAt).TotalDays <= 30,
                Discount = 0,
                StockStatus = stockStatus,
                PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD }).OrderBy(t => t.MinQuantity)
            };
        }
    }
}
