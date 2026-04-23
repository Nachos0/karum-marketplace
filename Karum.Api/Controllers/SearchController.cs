using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using Karum.Api.Data;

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
            if (string.IsNullOrWhiteSpace(q))
                return BadRequest("Query parameter 'q' is required.");

            // EF.Functions.ILike handles basic case-insensitivity in Postgres. 
            // In a production scenario, you would configure an unaccent extension on the DB and use it here.
            var searchStr = $"%{q}%";

            var products = await _context.Products
                .Include(p => p.Merchant)
                .Where(p => p.IsActive && 
                            (EF.Functions.ILike(p.NameAr, searchStr) || 
                             EF.Functions.ILike(p.NameEn, searchStr) ||
                             EF.Functions.ILike(p.Category, searchStr)))
                .Take(20)
                .Select(p => new
                {
                    p.Id,
                    p.NameAr,
                    p.ImageUrl,
                    p.Category,
                    p.BasePriceUSD, // Optional: parse exchange rate logic here if needed
                    MerchantName = p.Merchant != null ? p.Merchant.StoreName : ""
                })
                .ToListAsync();

            var merchants = await _context.Merchants
                .Where(m => m.IsActive && EF.Functions.ILike(m.StoreName, searchStr))
                .Take(10)
                .Select(m => new
                {
                    m.Id,
                    m.StoreName,
                    m.LogoUrl,
                    m.City
                })
                .ToListAsync();

            return Ok(new
            {
                Products = products,
                Merchants = merchants
            });
        }
    }
}
