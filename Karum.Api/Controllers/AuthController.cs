using System;
using System.Linq;
using System.Threading.Tasks;
using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class AuthController : ControllerBase
    {
        private readonly KarumDbContext _context;

        public AuthController(KarumDbContext context)
        {
            _context = context;
        }

        [HttpPost("register")]
        public async Task<IActionResult> Register([FromBody] RegisterRequest request)
        {
            if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
                return BadRequest("Email and Password are required.");

            if (await _context.Users.AnyAsync(u => u.Email == request.Email))
                return BadRequest("Email is already registered.");

            var newRetailer = new Retailer
            {
                Email = request.Email,
                FullName = request.FullName ?? "",
                StoreName = request.FullName ?? "New Store",
                PasswordHash = request.Password, // MVP Simple Storage
                Role = UserRole.Retailer
            };

            _context.Retailers.Add(newRetailer);
            await _context.SaveChangesAsync();

            return Ok(new {
                token = "dummy-jwt-token-for-mvp",
                user = new {
                    newRetailer.Id,
                    newRetailer.Email,
                    newRetailer.FullName,
                    newRetailer.PhotoUrl,
                    Role = newRetailer.Role.ToString()
                }
            });
        }

        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginRequest request)
        {
            if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
                return BadRequest("Email and Password are required.");

            var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == request.Email && u.PasswordHash == request.Password);

            if (user == null)
            {
                // In MVP check for Google Auth matches just with PasswordHash check bypassed if user doesn't use passwords, 
                // but since this is explicit email/pwd login, we fail.
                return Unauthorized("Invalid credentials.");
            }

            return Ok(new {
                token = "dummy-jwt-token-for-mvp",
                user = new {
                    user.Id,
                    user.Email,
                    user.FullName,
                    user.PhotoUrl,
                    Role = user.Role.ToString()
                }
            });
        }

        [HttpPost("google")]
        public async Task<IActionResult> GoogleAuth([FromBody] GoogleAuthRequest request)
        {
            if (string.IsNullOrEmpty(request.Email))
                return BadRequest("Email is required.");

            var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == request.Email);

            if (user == null)
            {
                // Automatically force role = Retailer
                var newRetailer = new Retailer
                {
                    Email = request.Email,
                    FullName = request.FullName ?? "",
                    PhotoUrl = request.PhotoUrl ?? "",
                    StoreName = request.FullName ?? "New Store",
                    Role = UserRole.Retailer
                };
                _context.Retailers.Add(newRetailer);
                user = newRetailer;

                await _context.SaveChangesAsync();
            }

            return Ok(new {
                token = "dummy-jwt-token-for-mvp",
                user = new {
                    user.Id,
                    user.Email,
                    user.FullName,
                    user.PhotoUrl,
                    Role = user.Role.ToString()
                }
            });
        }
    }

    public class RegisterRequest
    {
        public string Email { get; set; }
        public string Password { get; set; }
        public string FullName { get; set; }
    }

    public class LoginRequest
    {
        public string Email { get; set; }
        public string Password { get; set; }
    }

    public class GoogleAuthRequest
    {
        public string Email { get; set; }
        public string FullName { get; set; }
        public string PhotoUrl { get; set; }
    }
}
