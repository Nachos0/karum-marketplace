using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using System;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.IdentityModel.Tokens;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class MerchantsController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private const decimal CommissionRate = 0.02m;
        private const string JwtSecret = "karum-super-secret-jwt-key-2025-iraq-wholesale";

        public MerchantsController(KarumDbContext context) { _context = context; }

        private string GenerateJwt(Merchant merchant)
        {
            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(JwtSecret));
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

        // GET /api/merchants — only real registered merchants (no seed/mock filtering needed since they're all real)
        [HttpGet]
        public async Task<IActionResult> GetMerchants()
        {
            var merchants = await _context.Merchants
                .Where(m => m.IsActive)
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

        // GET /api/merchants/{id}
        [HttpGet("{id:guid}")]
        public async Task<IActionResult> GetMerchant(Guid id)
        {
            var merchant = await _context.Merchants
                .Where(m => m.Id == id && m.IsActive)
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

        // GET /api/merchants/{merchantId}/products
        [HttpGet("{merchantId}/products")]
        public async Task<IActionResult> GetMerchantProducts(Guid merchantId)
        {
            var merchant = await _context.Merchants
                .Where(m => m.Id == merchantId)
                .Select(m => new { m.StoreName })
                .FirstOrDefaultAsync();

            var products = await _context.Products
                .Include(p => p.PriceTiers)
                .Where(p => p.MerchantId == merchantId && p.IsActive)
                .OrderByDescending(p => p.IsFeatured)
                .ThenByDescending(p => p.CreatedAt)
                .ToListAsync();

            var result = products.Select(p => new {
                p.Id,
                p.NameAr,
                p.NameEn,
                p.Description,
                p.Category,
                p.SubCategory,
                p.BasePriceIQD,
                p.BasePriceUSD,
                p.ImageUrl,
                p.MerchantId,
                MerchantName = merchant?.StoreName ?? "",
                p.StockQuantity,
                p.MinOrderQuantity,
                p.IsFeatured,
                p.IsActive,
                Unit = p.Unit.ToString(),
                PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD }).ToList()
            });

            return Ok(result);
        }

        // GET /api/merchants/{id}/stats
        [HttpGet("{merchantId}/stats")]
        public async Task<IActionResult> GetStats(Guid merchantId)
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

        // GET /api/merchants/{id}/orders/past — completed/processing orders for web dashboard
        [HttpGet("{merchantId}/orders/past")]
        public async Task<IActionResult> GetPastOrders(Guid merchantId)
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

        // POST /api/merchants/register
        [HttpPost("register")]
        public async Task<IActionResult> RegisterMerchant([FromBody] MerchantRegisterDto request)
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
                Role = UserRole.Merchant
            };
            _context.Merchants.Add(merchant);
            await _context.SaveChangesAsync();

            return Ok(new {
                token = GenerateJwt(merchant),
                merchant = new { merchant.Id, merchant.Email, merchant.StoreName, merchant.FullName, Role = "Merchant" }
            });
        }

        // POST /api/merchants/login
        [HttpPost("login")]
        public async Task<IActionResult> LoginMerchant([FromBody] MerchantLoginDto request)
        {
            var merchant = await _context.Merchants
                .FirstOrDefaultAsync(m => m.Email == request.Email && m.PasswordHash == request.Password);
            if (merchant == null) return Unauthorized(new { message = "بيانات الدخول غير صحيحة" });

            return Ok(new {
                token = GenerateJwt(merchant),
                merchant = new { merchant.Id, merchant.Email, merchant.StoreName, merchant.FullName, merchant.PhoneNumber, Role = "Merchant" }
            });
        }

        // PUT /api/merchants/{id}/settings — update logo, banner, etc.
        [HttpPut("{merchantId}/settings")]
        public async Task<IActionResult> UpdateSettings(Guid merchantId, [FromBody] MerchantSettingsDto request)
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
