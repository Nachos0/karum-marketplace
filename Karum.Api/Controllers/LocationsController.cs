using Karum.Api.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class LocationsController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public LocationsController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpGet("iraq")]
        public async Task<IActionResult> GetIraqLocations()
        {
            var zones = await _context.DeliveryZones
                .Where(z => z.IsActive)
                .OrderBy(z => z.CityName)
                .ThenBy(z => z.NeighborhoodName)
                .Select(z => new { z.Id, city = z.CityName, district = z.NeighborhoodName })
                .ToListAsync();

            var grouped = zones
                .GroupBy(z => z.city)
                .Select(g => new
                {
                    city = g.Key,
                    districts = g.Select(d => new { d.Id, d.district }).ToList()
                })
                .ToList();

            return Ok(new { success = true, data = grouped });
        }
    }
}
