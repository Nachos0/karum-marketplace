using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using System;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Diagnostics;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.IdentityModel.Tokens;
using Microsoft.Extensions.Configuration;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class MerchantsController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private const decimal CommissionRate = 0.02m;
        private readonly string _jwtSecret;
        private static readonly HashSet<string> ReservedCatalogSlugs = new(StringComparer.OrdinalIgnoreCase)
        {
            "api", "admin", "catalog", "order", "orders", "m", "merchant", "merchants", "login", "register", "settings", "support"
        };

        public MerchantsController(KarumDbContext context, IConfiguration config)
        {
            _context = context;
            _jwtSecret = config["Jwt:Secret"] ?? Environment.GetEnvironmentVariable("JWT_SECRET") ?? "";
        }

        private string GenerateJwt(Merchant merchant)
        {
            if (string.IsNullOrWhiteSpace(_jwtSecret))
                throw new InvalidOperationException("JWT secret is missing.");
            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSecret));
            var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
            var claims = new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, merchant.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Email, merchant.Email),
                new Claim("role", merchant.Role.ToString()),
                new Claim("merchantId", merchant.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
            };
            var jwt = new JwtSecurityToken(
                issuer: "karum.iq",
                audience: "karum-mobile",
                claims: claims,
                expires: DateTime.UtcNow.AddDays(90),
                signingCredentials: creds
            );
            return new JwtSecurityTokenHandler().WriteToken(jwt);
        }

        [HttpGet]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetMerchants()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return Ok(new { success = true, data = Array.Empty<object>(), needsLocationSetup = true });

                var merchants = await _context.Merchants
                    .Where(m => m.IsActive && m.DeliveryZones.Contains(retailerZoneId.Value))
                    .Select(m => new {
                        m.Id, m.StoreName, m.Email,
                        m.MinimumOrderValueIQD, m.PhotoUrl,
                        m.LogoUrl, m.BannerUrl,
                        m.PhoneNumber, m.City,
                        VerificationStatus = m.VerificationStatus.ToString()
                    })
                    .ToListAsync();
                return Ok(new { success = true, data = merchants });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("{id:guid}")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetMerchant(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return BadRequest(new { success = false, message = "يرجى تحديد منطقتك أولاً" });

                var merchant = await _context.Merchants
                    .Where(m => m.Id == id && m.IsActive && m.DeliveryZones.Contains(retailerZoneId.Value))
                    .Select(m => new {
                        m.Id, m.StoreName, m.LogoUrl, m.BannerUrl,
                        m.PhoneNumber, m.WhatsAppNumber, m.City,
                        m.MinimumOrderValueIQD,
                        VerificationStatus = m.VerificationStatus.ToString(),
                        m.VerifiedAt
                    })
                    .FirstOrDefaultAsync();

                if (merchant == null)
                    return NotFound(new { success = false, message = "التاجر غير موجود" });

                var products = await _context.Products
                    .Include(p => p.PriceTiers)
                    .Where(p => p.MerchantId == id && p.IsActive)
                    .OrderByDescending(p => p.IsFeatured)
                    .ThenByDescending(p => p.CreatedAt)
                    .Take(50)
                    .Select(p => new {
                        p.Id, p.NameAr, p.NameEn, p.Category, p.SubCategory,
                        p.BasePriceIQD, p.BasePriceUSD, p.ImageUrl,
                        Unit = p.Unit.ToString(), p.StockQuantity, p.MinOrderQuantity, p.IsFeatured
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = new { merchant, products } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("{merchantId}/products")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetMerchantProducts(Guid merchantId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerZoneId = await GetRetailerZoneIdAsync();
                if (!retailerZoneId.HasValue)
                    return BadRequest(new { success = false, message = "يرجى تحديد منطقتك أولاً" });

                var merchant = await _context.Merchants
                    .Where(m => m.Id == merchantId && m.IsActive && m.DeliveryZones.Contains(retailerZoneId.Value))
                    .Select(m => new { m.StoreName })
                    .FirstOrDefaultAsync();
                if (merchant == null)
                    return NotFound(new { success = false, message = "الموزع غير متاح في منطقتك" });

                var products = await _context.Products
                    .Include(p => p.PriceTiers)
                    .Where(p => p.MerchantId == merchantId && p.IsActive)
                    .OrderByDescending(p => p.IsFeatured)
                    .ThenByDescending(p => p.CreatedAt)
                    .ToListAsync();

                var result = products.Select(p => new {
                    p.Id, p.NameAr, p.NameEn, p.Description, p.Category, p.SubCategory,
                    p.BasePriceIQD, p.BasePriceUSD, p.ImageUrl, p.MerchantId,
                    MerchantName = merchant?.StoreName ?? "",
                    p.StockQuantity, p.MinOrderQuantity, p.IsFeatured, p.IsActive,
                    Unit = p.Unit.ToString(),
                    PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD }).ToList()
                });

                return Ok(new { success = true, data = result });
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

        [HttpGet("{merchantId}/stats")]
        public async Task<IActionResult> GetStats(Guid merchantId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var orders = await _context.Orders
                    .Where(o => o.MerchantId == merchantId)
                    .Include(o => o.OrderItems)
                    .ToListAsync();

                var activeOrders = orders.Count(o => o.Status == OrderStatus.Pending);
                var totalRevenueIQD = orders
                    .Where(o => o.Status == OrderStatus.Preparing || o.Status == OrderStatus.Delivered)
                    .Sum(o => o.FinalTotalIQD);
                var commission = totalRevenueIQD * CommissionRate;
                var netRevenue = totalRevenueIQD - commission;
                var productCount = await _context.Products.CountAsync(p => p.MerchantId == merchantId && p.IsActive);

                return Ok(new { activeOrders, totalRevenueIQD, commission, netRevenue, productCount });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("{merchantId}/orders/past")]
        public async Task<IActionResult> GetPastOrders(Guid merchantId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var orders = await _context.Orders
                    .Where(o => o.MerchantId == merchantId &&
                           (o.Status == OrderStatus.Preparing || o.Status == OrderStatus.Delivered))
                    .Include(o => o.OrderItems)
                    .Include(o => o.Retailer)
                    .OrderByDescending(o => o.OrderDate)
                    .Select(o => new {
                        o.Id, o.OrderDate, o.FinalTotalIQD,
                        Status = o.Status.ToString(),
                        RetailerName = o.Retailer != null ? o.Retailer.StoreName : "زبون",
                        ItemCount = o.OrderItems.Count
                    })
                    .ToListAsync();
                return Ok(orders);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("register")]
        public async Task<IActionResult> RegisterMerchant([FromBody] MerchantRegisterDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
                    return BadRequest("Email and Password are required.");
                if (await _context.Users.AnyAsync(u => u.Email == request.Email))
                    return BadRequest("Email is already registered.");

                var merchant = new Merchant
                {
                    Email = request.Email,
                    PasswordHash = request.Password,
                    FullName = request.OwnerName ?? "",
                    StoreName = request.StoreName ?? request.OwnerName ?? "New Business",
                    MinimumOrderValueIQD = request.MinimumOrderIQD > 0 ? request.MinimumOrderIQD : 50000,
                    IsActive = true,
                    Role = UserRole.Merchant,
                    CatalogMode = MerchantCatalogMode.Private,
                    IsCatalogActive = true
                };
                merchant.CatalogSlug = await GenerateUniqueCatalogSlugAsync(merchant.StoreName);
                _context.Merchants.Add(merchant);
                await _context.SaveChangesAsync();

                return Ok(new {
                    token = GenerateJwt(merchant),
                    merchant = new { merchant.Id, merchant.Email, merchant.StoreName, merchant.FullName, Role = "Merchant" }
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

        [HttpPost("login")]
        public async Task<IActionResult> LoginMerchant([FromBody] MerchantLoginDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchant = await _context.Merchants
                    .FirstOrDefaultAsync(m => m.Email == request.Email && m.PasswordHash == request.Password);
                if (merchant == null) return Unauthorized(new { message = "بيانات الدخول غير صحيحة" });

                return Ok(new {
                    token = GenerateJwt(merchant),
                    merchant = new { merchant.Id, merchant.Email, merchant.StoreName, merchant.FullName, merchant.PhoneNumber, Role = "Merchant" }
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

        [HttpPut("{merchantId}/settings")]
        public async Task<IActionResult> UpdateSettings(Guid merchantId, [FromBody] MerchantSettingsDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                if (!string.IsNullOrWhiteSpace(request.StoreName)) merchant.StoreName = request.StoreName;
                if (!string.IsNullOrWhiteSpace(request.LogoUrl)) merchant.LogoUrl = request.LogoUrl;
                if (!string.IsNullOrWhiteSpace(request.BannerUrl)) merchant.BannerUrl = request.BannerUrl;
                if (!string.IsNullOrWhiteSpace(request.PhoneNumber)) merchant.PhoneNumber = request.PhoneNumber;

                await _context.SaveChangesAsync();
                return Ok(new { merchant.Id, merchant.StoreName, merchant.LogoUrl, merchant.BannerUrl });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private static string Slugify(string input)
        {
            var raw = (input ?? string.Empty).Trim().ToLowerInvariant();
            raw = Regex.Replace(raw, @"[^a-z0-9]+", "-");
            raw = Regex.Replace(raw, @"-+", "-").Trim('-');
            if (raw.Length < 3) raw = $"merchant-{Guid.NewGuid().ToString("N")[..6]}";
            return raw.Length > 50 ? raw[..50].Trim('-') : raw;
        }

        private async Task<string> GenerateUniqueCatalogSlugAsync(string storeName)
        {
            var baseSlug = Slugify(storeName);
            if (ReservedCatalogSlugs.Contains(baseSlug)) baseSlug = $"shop-{baseSlug}";
            var slug = baseSlug;
            var n = 2;
            while (await _context.Merchants.AnyAsync(m => m.CatalogSlug.ToLower() == slug))
            {
                var suffix = $"-{n++}";
                var trimmed = baseSlug.Length + suffix.Length > 50 ? baseSlug[..(50 - suffix.Length)] : baseSlug;
                slug = $"{trimmed}{suffix}";
            }
            return slug;
        }
    }

    public class MerchantRegisterDto
    {
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        public string? OwnerName { get; set; }
        public string? StoreName { get; set; }
        public decimal MinimumOrderIQD { get; set; } = 50000;
    }

    public class MerchantLoginDto
    {
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
    }

    public class MerchantSettingsDto
    {
        public string? StoreName { get; set; }
        public string? LogoUrl { get; set; }
        public string? BannerUrl { get; set; }
        public string? PhoneNumber { get; set; }
    }

}
