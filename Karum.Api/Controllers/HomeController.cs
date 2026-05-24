using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Security.Claims;
using System;
using System.Collections.Generic;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class HomeController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public HomeController(KarumDbContext context)
        {
            _context = context;
        }

        /// <summary>
        /// GET /api/home
        /// Returns all data needed for the home screen in one call.
        /// Auth optional — personalised sections (reorderSuggestions) only populated when authenticated.
        /// </summary>
        [HttpGet]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetHomeData()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var sub = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
                if (!Guid.TryParse(sub, out var userId))
                    return Unauthorized();

                var retailerZoneId = await _context.Retailers
                    .Where(r => r.Id == userId)
                    .Select(r => r.NeighborhoodZoneId)
                    .FirstOrDefaultAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new
                    {
                        success = true,
                        needsLocationSetup = true,
                        data = new { bannerSlides = Array.Empty<object>(), featuredMerchants = Array.Empty<object>(), activePromotions = Array.Empty<object>(), topSellers = Array.Empty<object>(), newArrivals = Array.Empty<object>(), reorderSuggestions = Array.Empty<object>(), exchangeRate = 1310m }
                    });

                // ── exchange rate ────────────────────────────────────────────
                var exchangeRate = await _context.ExchangeRates
                    .OrderByDescending(e => e.CreatedAt)
                    .Select(e => (decimal?)e.USDtoIQD)
                    .FirstOrDefaultAsync() ?? 1310m;

                var now = DateTime.UtcNow;

                // ── banner slides (static for v1) ────────────────────────────
                var bannerSlides = new[]
                {
                    new { id = "b1", bg = "#B85A2C", eyebrow = "RAMADAN OFFER", title = "عروض رمضان المميزة", sub = "خصم حتى ٣٠٪ على طلبات الجملة هذا الأسبوع", cta = "تسوّق الآن", icon = "📦" },
                    new { id = "b2", bg = "#1F5FCF", eyebrow = "KARUM PAY", title = "الدفع الآجل قريباً", sub = "اطلب الآن وادفع خلال ٣٠ يوماً — قيد التطوير", cta = "اعرف أكثر", icon = "💳" },
                    new { id = "b3", bg = "#177348", eyebrow = "FREE DELIVERY", title = "توصيل مجاني", sub = "للطلبات فوق ٢٠٠٬٠٠٠ د.ع — لفترة محدودة", cta = "ابدأ التسوّق", icon = "🚚" },
                };

                // ── active promotions / flash deals ──────────────────────────
                var promos = await _context.Promotions
                    .Include(p => p.Product).ThenInclude(p => p!.Merchant)
                    .Where(p => p.IsActive && p.StartsAt <= now && p.EndsAt >= now
                             && p.Product != null && p.Product.IsActive
                             && p.Product.Merchant != null && p.Product.Merchant.IsActive && p.Product.Merchant.DeliveryZones.Contains(retailerZoneId.Value)
                             && (p.MaxRedemptions == null || p.RedeemedCount < p.MaxRedemptions))
                    .OrderBy(p => p.EndsAt)
                    .Take(8)
                    .ToListAsync();

                var activePromotions = promos.Select(p =>
                {
                    var baseIQD = p.Product!.BasePriceIQD > 0 ? p.Product.BasePriceIQD : p.Product.BasePriceUSD * exchangeRate;
                    var dealIQD = p.DiscountType == DiscountType.Percentage
                        ? baseIQD * (1 - p.DiscountValue / 100m)
                        : Math.Max(0, baseIQD - p.DiscountValue);
                    return new
                    {
                        p.Id,
                        productId = p.ProductId,
                        productName = p.Product.NameAr,
                        imageUrl = p.Product.ImageUrl,
                        merchantId = p.Product.MerchantId,
                        merchantName = p.Product.Merchant?.StoreName ?? "",
                        originalPriceIQD = baseIQD,
                        dealPriceIQD = dealIQD,
                        discountType = p.DiscountType.ToString(),
                        discountValue = p.DiscountValue,
                        p.StartsAt,
                        p.EndsAt,
                        secondsRemaining = (int)(p.EndsAt - now).TotalSeconds,
                        unit = p.Product.Unit.ToString()
                    };
                }).ToList();

                // ── featured / premier merchants ─────────────────────────────
                var featuredMerchants = await _context.Merchants
                    .Where(m => m.IsActive && m.DeliveryZones.Contains(retailerZoneId.Value) && (m.VerificationStatus == VerificationStatus.Premium || m.VerificationStatus == VerificationStatus.Verified))
                    .OrderByDescending(m => m.VerificationStatus)
                    .Take(6)
                    .Select(m => new
                    {
                        m.Id,
                        storeName = m.StoreName,
                        logoUrl = m.LogoUrl,
                        m.City,
                        isPremier = m.VerificationStatus == VerificationStatus.Premium,
                        isVerified = m.VerificationStatus == VerificationStatus.Verified || m.VerificationStatus == VerificationStatus.Premium,
                        m.MinimumOrderValueIQD
                    })
                    .ToListAsync();

                // ── top sellers (hot / best this week) ───────────────────────
                var weekAgo = now.AddDays(-7);
                var hotProductIds = await _context.OrderItems
                    .Include(oi => oi.Order)
                    .Where(oi => oi.Order != null && oi.Order.OrderDate >= weekAgo)
                    .GroupBy(oi => oi.ProductId)
                    .OrderByDescending(g => g.Sum(x => x.Quantity))
                    .Select(g => g.Key)
                    .Take(8)
                    .ToListAsync();

                var topSellers = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && hotProductIds.Contains(p.Id))
                    .Where(p => p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                    .ToListAsync();

                // preserve the ordering by hotness
                var topSellersOrdered = hotProductIds
                    .Select(id => topSellers.FirstOrDefault(p => p.Id == id))
                    .Where(p => p != null)
                    .Select(p => MapProduct(p!, exchangeRate))
                    .ToList();

                // fallback: featured products if no recent orders
                if (topSellersOrdered.Count < 4)
                {
                    var fallback = await _context.Products
                        .Include(p => p.Merchant)
                        .Include(p => p.PriceTiers)
                        .Where(p => p.IsActive && p.IsFeatured && !hotProductIds.Contains(p.Id))
                        .Where(p => p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                        .Take(8 - topSellersOrdered.Count)
                        .ToListAsync();
                    topSellersOrdered.AddRange(fallback.Select(p => MapProduct(p, exchangeRate)));
                }

                // ── new arrivals ──────────────────────────────────────────────
                var thirtyDaysAgo = now.AddDays(-30);
                var newArrivals = await _context.Products
                    .Include(p => p.Merchant)
                    .Include(p => p.PriceTiers)
                    .Where(p => p.IsActive && p.CreatedAt >= thirtyDaysAgo)
                    .Where(p => p.Merchant != null && p.Merchant.IsActive && p.Merchant.DeliveryZones.Contains(retailerZoneId.Value))
                    .OrderByDescending(p => p.CreatedAt)
                    .Take(6)
                    .ToListAsync();

                // ── reorder suggestions (auth only) ───────────────────────────
                object reorderSuggestions = Array.Empty<object>();
                if (userId != Guid.Empty)
                {
                    var lastDelivered = await _context.Orders
                        .Include(o => o.OrderItems).ThenInclude(i => i.Product).ThenInclude(p => p!.Merchant)
                        .Where(o => o.RetailerId == userId && o.Status == OrderStatus.Delivered)
                        .OrderByDescending(o => o.OrderDate)
                        .FirstOrDefaultAsync();

                    if (lastDelivered != null)
                    {
                        reorderSuggestions = new
                        {
                            orderId = lastDelivered.Id,
                            orderNumber = lastDelivered.OrderNumber,
                            merchantId = lastDelivered.MerchantId,
                            merchantName = lastDelivered.Merchant?.StoreName ?? "",
                            itemCount = lastDelivered.OrderItems.Count,
                            totalIQD = lastDelivered.FinalTotalIQD,
                            items = lastDelivered.OrderItems.Take(5).Select(i => new
                            {
                                productId = i.ProductId,
                                productName = i.Product?.NameAr ?? "",
                                imageUrl = i.Product?.ImageUrl,
                                qty = i.Quantity,
                                unitPriceIQD = i.UnitPriceIQD
                            })
                        };
                    }
                }

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        bannerSlides,
                        featuredMerchants,
                        activePromotions,
                        topSellers = topSellersOrdered,
                        newArrivals = newArrivals.Select(p => MapProduct(p, exchangeRate)),
                        reorderSuggestions,
                        exchangeRate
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

        private static object MapProduct(Product p, decimal exchangeRate)
        {
            var baseIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : p.BasePriceUSD * exchangeRate;
            // IsNew = created within last 14 days
            var isNew = (DateTime.UtcNow - p.CreatedAt).TotalDays <= 14;
            return new
            {
                p.Id,
                p.NameAr,
                p.NameEn,
                p.Category,
                unit = p.Unit.ToString(),
                p.ImageUrl,
                priceIQD = baseIQD,
                p.StockQuantity,
                isNew,
                p.IsFeatured,
                merchantId = p.MerchantId,
                merchantName = p.Merchant?.StoreName ?? "",
                stockStatus = p.StockQuantity <= 0 ? "نفدت الكمية"
                            : p.StockQuantity <= 10 ? "كمية محدودة"
                            : "متوفر",
                priceTiers = p.PriceTiers?.OrderBy(t => t.MinQuantity).Select(t => new
                {
                    minQty = t.MinQuantity,
                    priceIQD = t.PriceIQD,
                    isBest = false
                })
            };
        }
    }
}
