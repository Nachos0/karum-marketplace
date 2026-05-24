using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System;
using System.Security.Claims;
using Karum.Api.Data;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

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
        [Authorize(Roles = "Retailer")]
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
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { success = true, data = Array.Empty<object>(), pagination = new { page, pageSize, total = 0 }, needsLocationSetup = true });

                var query = _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value));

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
                var now = DateTime.UtcNow;
                var activePromos = await _context.Promotions
                    .Where(pr => productIdList.Contains(pr.ProductId) &&
                                 pr.IsActive &&
                                 pr.StartsAt <= now &&
                                 pr.EndsAt >= now &&
                                 (pr.MaxRedemptions == null || pr.RedeemedCount < pr.MaxRedemptions))
                    .GroupBy(pr => pr.ProductId)
                    .Select(g => g.OrderByDescending(x => x.DiscountType == Models.DiscountType.Percentage ? x.DiscountValue : 0)
                                  .ThenBy(x => x.EndsAt)
                                  .First())
                    .ToListAsync();
                var promoByProduct = activePromos.ToDictionary(p => p.ProductId, p => p);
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
                    Promo = promoByProduct.TryGetValue(p.Id, out var promo) ? promo : null,
                    BasePriceIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate,
                    p.Id, p.NameAr, p.NameEn, p.Description, p.Category, p.SubCategory,
                    p.BasePriceUSD,
                    Unit = p.Unit.ToString(), p.ImageUrl, p.MerchantId,
                    MerchantName = p.Merchant?.StoreName ?? "",
                    MerchantLogoUrl = p.Merchant?.LogoUrl ?? "",
                    p.StockQuantity, p.MinOrderQuantity, p.IsFeatured,
                    IsNew = (DateTime.UtcNow - p.CreatedAt).TotalDays <= 14,
                    originalPriceIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate,
                    dealPriceIQD = promoByProduct.TryGetValue(p.Id, out var pr)
                        ? (pr.DiscountType == Models.DiscountType.Percentage
                            ? (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate) * (1 - pr.DiscountValue / 100m)
                            : Math.Max(0, (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate) - pr.DiscountValue))
                        : (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate),
                    Discount = promoByProduct.TryGetValue(p.Id, out var p2)
                        ? (p2.DiscountType == Models.DiscountType.Percentage
                            ? (int)Math.Round(p2.DiscountValue)
                            : (int)Math.Round(((p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate) > 0
                                ? (p2.DiscountValue / (p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate)) * 100m
                                : 0m)))
                        : 0,
                    discountType = promoByProduct.TryGetValue(p.Id, out var p3) ? p3.DiscountType.ToString() : null,
                    discountValue = promoByProduct.TryGetValue(p.Id, out var p4) ? p4.DiscountValue : (decimal?)null,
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
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetProduct(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return BadRequest(new { success = false, message = "يرجى تحديد منطقتك أولاً" });

                var product = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .FirstOrDefaultAsync(p => p.Id == id && p.IsActive && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value));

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
                var now = DateTime.UtcNow;
                var activePromo = await _context.Promotions
                    .Where(pr => pr.ProductId == product.Id &&
                                 pr.IsActive &&
                                 pr.StartsAt <= now &&
                                 pr.EndsAt >= now &&
                                 (pr.MaxRedemptions == null || pr.RedeemedCount < pr.MaxRedemptions))
                    .OrderByDescending(pr => pr.DiscountType == Models.DiscountType.Percentage ? pr.DiscountValue : 0)
                    .ThenBy(pr => pr.EndsAt)
                    .FirstOrDefaultAsync();

                var dealPriceIQD = activePromo == null
                    ? basePriceIQD
                    : (activePromo.DiscountType == Models.DiscountType.Percentage
                        ? basePriceIQD * (1 - activePromo.DiscountValue / 100m)
                        : Math.Max(0, basePriceIQD - activePromo.DiscountValue));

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
                        originalPriceIQD = basePriceIQD,
                        dealPriceIQD = dealPriceIQD,
                        Discount = activePromo == null
                            ? 0
                            : (activePromo.DiscountType == Models.DiscountType.Percentage
                                ? (int)Math.Round(activePromo.DiscountValue)
                                : (int)Math.Round(basePriceIQD > 0 ? (activePromo.DiscountValue / basePriceIQD) * 100m : 0m)),
                        discountType = activePromo?.DiscountType.ToString(),
                        discountValue = activePromo?.DiscountValue,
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

        [HttpGet("new")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetNewProducts([FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { success = true, data = Array.Empty<object>(), needsLocationSetup = true });
                var cutoff = DateTime.UtcNow.AddDays(-30);
                var products = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.CreatedAt >= cutoff && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                    .OrderByDescending(p => p.CreatedAt)
                    .Take(pageSize)
                    .ToListAsync();

                // fallback: if no recent products, return latest
                if (!products.Any())
                {
                    products = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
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
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetSpecialProducts([FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var exchangeRate = await GetExchangeRateAsync();
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { success = true, data = Array.Empty<object>(), needsLocationSetup = true });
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
                        .Where(p => p.IsActive && topProductIds.Contains(p.Id) && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                        .ToListAsync();
                    products = products.OrderBy(p => topProductIds.IndexOf(p.Id)).ToList();
                }
                else
                {
                    // fallback: featured products
                    products = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive && p.IsFeatured && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                        .OrderByDescending(p => p.CreatedAt)
                        .Take(pageSize)
                        .ToListAsync();

                    if (!products.Any())
                    {
                        products = await _context.Products
                            .Include(p => p.Merchant)
                            .Include(p => p.PriceTiers)
                            .Where(p => p.IsActive && p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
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
