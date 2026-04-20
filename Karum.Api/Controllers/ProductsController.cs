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
        public async Task<IActionResult> GetProducts()
        {
            var products = await _context.Products
                .Where(p => p.IsActive)
                .Include(p => p.Merchant)
                .Select(p => new {
                    p.Id,
                    p.Name,
                    p.Description,
                    p.Category,
                    p.BasePriceUSD,
                    p.ImageUrl,
                    p.MerchantId,
                    p.StockQuantity,
                    MerchantName = p.Merchant != null ? p.Merchant.BusinessName : ""
                })
                .ToListAsync();
            return Ok(products);
        }
    }
}
