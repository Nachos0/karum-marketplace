using System;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class AuthController : ControllerBase
    {
        private readonly KarumDbContext _context;
        // In production: pull from IConfiguration / environment variable
        private const string JwtSecret = "karum-super-secret-jwt-key-2025-iraq-wholesale";

        public AuthController(KarumDbContext context)
        {
            _context = context;
        }

        // ──────────────────────────────────────────────────────────────────────
        // POST /api/auth/send-otp
        // Generates a 6-digit OTP and stores it. Returns the code in the
        // response body (MVP). In production, send via SMS gateway instead.
        // ──────────────────────────────────────────────────────────────────────
        [HttpPost("send-otp")]
        public async Task<IActionResult> SendOtp([FromBody] SendOtpRequest request)
        {
            if (string.IsNullOrWhiteSpace(request.PhoneNumber))
                return BadRequest(new { error = "phone_required", message = "رقم الهاتف مطلوب" });

            // Normalise: ensure +964 prefix
            var phone = NormalisePhone(request.PhoneNumber);

            // Expire any previous unused codes for this number
            var old = await _context.OtpCodes
                .Where(o => o.PhoneNumber == phone && !o.IsUsed)
                .ToListAsync();
            _context.OtpCodes.RemoveRange(old);

            // Generate 6-digit code
            var code = new Random().Next(100000, 999999).ToString();

            _context.OtpCodes.Add(new OtpCode
            {
                PhoneNumber = phone,
                Code = code,
                ExpiresAt = DateTime.UtcNow.AddMinutes(5)
            });
            await _context.SaveChangesAsync();

            // ── SMS integration hook ──────────────────────────────────────────
            // Replace the block below with your SMS provider:
            //
            //   OPTION A – Twilio:
            //     var twilio = new TwilioRestClient(accountSid, authToken);
            //     await MessageResource.CreateAsync(
            //         body: $"رمز تحقق كاروم: {code}",
            //         from: new PhoneNumber("+1415XXXXXXX"),
            //         to:   new PhoneNumber(phone));
            //
            //   OPTION B – Iraqi SMS Gateway (e.g., ZAINtech / Asia Cell API):
            //     await _smsService.SendAsync(phone, $"رمز كاروم: {code}");
            //
            // For MVP we return the code directly so you can test without SMS:
            // ─────────────────────────────────────────────────────────────────
            Console.WriteLine($"[OTP] Phone: {phone}  Code: {code}");  // server log

            return Ok(new
            {
                message = "تم إرسال رمز التحقق",
                phone,
                // Remove `devCode` below before going to production:
                devCode = code
            });
        }

        // ──────────────────────────────────────────────────────────────────────
        // POST /api/auth/verify-otp
        // Validates the OTP, creates Retailer if new, returns JWT + user info.
        // ──────────────────────────────────────────────────────────────────────
        [HttpPost("verify-otp")]
        public async Task<IActionResult> VerifyOtp([FromBody] VerifyOtpRequest request)
        {
            if (string.IsNullOrWhiteSpace(request.PhoneNumber) || string.IsNullOrWhiteSpace(request.Code))
                return BadRequest(new { error = "fields_required" });

            var phone = NormalisePhone(request.PhoneNumber);

            var otp = await _context.OtpCodes
                .Where(o => o.PhoneNumber == phone && o.Code == request.Code && !o.IsUsed)
                .OrderByDescending(o => o.CreatedAt)
                .FirstOrDefaultAsync();

            if (otp == null)
                return BadRequest(new { error = "invalid_code", message = "الرمز غير صحيح" });

            if (otp.ExpiresAt < DateTime.UtcNow)
                return BadRequest(new { error = "expired_code", message = "انتهت صلاحية الرمز، اطلب رمزاً جديداً" });

            // Mark used
            otp.IsUsed = true;

            // Find or create Retailer by phone number
            var retailer = await _context.Retailers
                .Include(r => r.ReferredByUser)
                .FirstOrDefaultAsync(r => r.PhoneNumber == phone);

            bool isNew = retailer == null;
            if (isNew)
            {
                Guid? referredById = null;
                if (!string.IsNullOrWhiteSpace(request.ReferralCode))
                {
                    var referrer = await _context.Users.FirstOrDefaultAsync(u => u.ReferralCode == request.ReferralCode.ToUpper());
                    if (referrer != null)
                        referredById = referrer.Id;
                }

                retailer = new Retailer
                {
                    PhoneNumber = phone,
                    Email = $"{phone.Replace("+", "")}@karum.phone",
                    FullName = request.FullName ?? "",
                    StoreName = request.StoreName ?? "متجر جديد",
                    IsVerified = true,
                    Role = UserRole.Retailer,
                    ReferredByUserId = referredById,
                    // Generate unique 6-8 char code
                    ReferralCode = "KAR-" + Guid.NewGuid().ToString().Substring(0, 5).ToUpper()
                };
                
                _context.Retailers.Add(retailer);
                
                // Initialize Wallet and Credit
                _context.Wallets.Add(new Wallet { UserId = retailer.Id });
                _context.RetailerCredits.Add(new RetailerCredit { RetailerId = retailer.Id, CreditLimitIQD = 0, CreditScore = 50 });
            }
            else if (!string.IsNullOrWhiteSpace(request.FullName))
            {
                retailer.FullName = request.FullName;
            }

            await _context.SaveChangesAsync();

            var token = GenerateJwt(retailer);

            return Ok(new
            {
                token,
                isNewUser = isNew,
                user = new
                {
                    retailer.Id,
                    retailer.Email,
                    retailer.FullName,
                    retailer.PhotoUrl,
                    retailer.PhoneNumber,
                    Role = retailer.Role.ToString()
                }
            });
        }

        // ──────────────────────────────────────────────────────────────────────
        // Existing email/password endpoints — kept for backward compatibility
        // ──────────────────────────────────────────────────────────────────────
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
                PasswordHash = request.Password,
                Role = UserRole.Retailer
            };
            _context.Retailers.Add(newRetailer);
            await _context.SaveChangesAsync();

            return Ok(new { token = GenerateJwt(newRetailer), user = UserDto(newRetailer) });
        }

        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginRequest request)
        {
            if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
                return BadRequest(new { message = "البريد الإلكتروني وكلمة المرور مطلوبان" });

            var user = await _context.Users
                .FirstOrDefaultAsync(u => u.Email == request.Email && u.PasswordHash == request.Password);
            if (user == null) return Unauthorized(new { message = "بيانات الدخول غير صحيحة" });

            return Ok(new { token = GenerateJwt(user), user = UserDto(user) });
        }

        [HttpPost("google")]
        public async Task<IActionResult> GoogleAuth([FromBody] GoogleAuthRequest request)
        {
            if (string.IsNullOrEmpty(request.Email)) return BadRequest("Email is required.");

            var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == request.Email);
            if (user == null)
            {
                var r = new Retailer
                {
                    Email = request.Email,
                    FullName = request.FullName ?? "",
                    PhotoUrl = request.PhotoUrl ?? "",
                    StoreName = request.FullName ?? "New Store",
                    Role = UserRole.Retailer
                };
                _context.Retailers.Add(r);
                user = r;
                await _context.SaveChangesAsync();
            }
            return Ok(new { token = GenerateJwt(user), user = UserDto(user) });
        }

        // ──────────────────────────────────────────────────────────────────────
        // Private helpers
        // ──────────────────────────────────────────────────────────────────────
        private static string NormalisePhone(string phone)
        {
            phone = phone.Trim().Replace(" ", "").Replace("-", "");
            if (phone.StartsWith("07")) phone = "+964" + phone[1..];
            if (phone.StartsWith("964") && !phone.StartsWith("+")) phone = "+" + phone;
            if (!phone.StartsWith("+")) phone = "+964" + phone;
            return phone;
        }

        private string GenerateJwt(User user)
        {
            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(JwtSecret));
            var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
            var claims = new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Email, user.Email),
                new Claim("role", user.Role.ToString()),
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

        private static object UserDto(User u) => new
        {
            u.Id, u.Email, u.FullName, u.PhotoUrl,
            Role = u.Role.ToString()
        };
    }

    // ── DTOs ──────────────────────────────────────────────────────────────────
    public class SendOtpRequest
    {
        public string PhoneNumber { get; set; } = string.Empty;
    }

    public class VerifyOtpRequest
    {
        public string PhoneNumber { get; set; } = string.Empty;
        public string Code { get; set; } = string.Empty;
        public string? FullName { get; set; }
        public string? StoreName { get; set; }
        public string? ReferralCode { get; set; }
    }

    public class RegisterRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
    }

    public class LoginRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
    }

    public class GoogleAuthRequest
    {
        public string Email { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string PhotoUrl { get; set; } = string.Empty;
    }
}
