using Microsoft.AspNetCore.Mvc;
using System.Threading.Tasks;
using Karum.Api.Services;
using Karum.Api.DTOs;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class AdminController : ControllerBase
    {
        private readonly IAdminService _adminService;

        public AdminController(IAdminService adminService)
        {
            _adminService = adminService;
        }

        [HttpPost("exchange-rate")]
        public async Task<IActionResult> UpdateExchangeRate([FromBody] UpdateExchangeRateDto dto)
        {
            await _adminService.UpdateExchangeRateAsync(dto.NewExchangeRate);
            return Ok();
        }

        [HttpPost("verify-user")]
        public async Task<IActionResult> VerifyUser([FromBody] VerifyUserDto dto)
        {
            await _adminService.ToggleUserVerificationAsync(dto.UserId, dto.IsVerified);
            return Ok();
        }
    }
}
