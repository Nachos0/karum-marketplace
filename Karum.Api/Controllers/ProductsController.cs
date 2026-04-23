using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using System.Linq;
using System.Threading.Tasks;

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
            [FromQuery] Guid? merchantId = null)
        {
            var query = _context.Products
                .Include(p => p.Merchant)
                .Include(p => p.PriceTiers)
                .Where(p => p.IsActive);

            if (!string.IsNullOrEmpty(category))
                query = query.Where(p => p.Category == category);

            if (merchantId.HasValue && merchantId.Value != Guid.Empty)
                query = query.Where(p => p.MerchantId == merchantId.Value);

            var totalCount = await query.CountAsync();

            var products = await query
                .OrderByDescending(p => p.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .ToListAsync();

            // Fetch live exchange rate
            var exchangeRateRecord = await _context.ExchangeRates.OrderByDescending(e => e.CreatedAt).FirstOrDefaultAsync();
            var exchangeRate = exchangeRateRecord?.USDtoIQD ?? 1310m;

            var result = products.Select(p => 
            {
                var basePriceIQD = p.BasePriceIQD > 0 ? p.BasePriceIQD : (p.BasePriceUSD * exchangeRate);
                
                string stockStatus = "نفدت الكمية"; // Out of stock
                if (p.StockQuantity > p.ReorderPoint * 2) stockStatus = "متوفر"; // In Stock
                else if (p.StockQuantity > 0) stockStatus = "كمية محدودة"; // Limited quantity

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
                    MerchantName = p.Merchant != null ? p.Merchant.StoreName : "",
                    p.StockQuantity,
                    p.MinOrderQuantity,
                    StockStatus = stockStatus,
                    PriceTiers = p.PriceTiers.Select(t => new { t.MinQuantity, t.PriceIQD }).OrderBy(t => t.MinQuantity).ToList()
                };
            });

            return Ok(new
            {
                TotalItems = totalCount,
                Page = page,
                PageSize = pageSize,
                TotalPages = (int)System.Math.Ceiling((double)totalCount / pageSize),
                Items = result
            });
        }
    }
}
