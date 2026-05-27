using System;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Diagnostics;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.AspNetCore.RateLimiting;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class AuthController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly IConfiguration _configuration;
        private readonly IWebHostEnvironment _environment;

        public AuthController(KarumDbContext context, IConfiguration configuration, IWebHostEnvironment environment)
        {
            _context = context;
            _configuration = configuration;
            _environment = environment;
        }

        [HttpPost("send-otp")]
        [EnableRateLimiting("auth-send-otp")]
        public async Task<IActionResult> SendOtp([FromBody] SendOtpRequest request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrWhiteSpace(request.PhoneNumber))
                    return BadRequest(new { error = "phone_required", message = "رقم الهاتف مطلوب" });

                var phone = NormalisePhone(request.PhoneNumber);
                if (!IsSupportedIraqiPhone(phone))
                    return BadRequest(new { error = "invalid_phone", message = "رقم الهاتف غير صحيح" });

                var old = await _context.OtpCodes
                    .Where(o => o.PhoneNumber == phone && !o.IsUsed)
                    .ToListAsync();
                _context.OtpCodes.RemoveRange(old);

                var code = new Random().Next(100000, 999999).ToString();

                _context.OtpCodes.Add(new OtpCode
                {
                    PhoneNumber = phone,
                    Code = code,
                    ExpiresAt = DateTime.UtcNow.AddMinutes(5)
                });
                await _context.SaveChangesAsync();

                Console.WriteLine($"[OTP] Phone: {phone}  Code: {code}");

                if (_environment.IsDevelopment())
                {
                    return Ok(new { message = "تم إرسال رمز التحقق", phone, devCode = code });
                }
                return Ok(new { message = "تم إرسال رمز التحقق", phone });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("verify-otp")]
        [EnableRateLimiting("auth-verify-otp")]
        public async Task<IActionResult> VerifyOtp([FromBody] VerifyOtpRequest request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrWhiteSpace(request.PhoneNumber) || string.IsNullOrWhiteSpace(request.Code))
                    return BadRequest(new { error = "fields_required" });

                var phone = NormalisePhone(request.PhoneNumber);
                if (!IsSupportedIraqiPhone(phone))
                    return BadRequest(new { error = "invalid_phone", message = "رقم الهاتف غير صحيح" });

                var otp = await _context.OtpCodes
                    .Where(o => o.PhoneNumber == phone && o.Code == request.Code && !o.IsUsed)
                    .OrderByDescending(o => o.CreatedAt)
                    .FirstOrDefaultAsync();

                if (otp == null)
                    return BadRequest(new { error = "invalid_code", message = "الرمز غير صحيح" });

                if (otp.ExpiresAt < DateTime.UtcNow)
                    return BadRequest(new { error = "expired_code", message = "انتهت صلاحية الرمز، اطلب رمزاً جديداً" });

                otp.IsUsed = true;

                // Check super admins first — admin panel login
                var superAdmin = await _context.SuperAdmins.FirstOrDefaultAsync(a => a.PhoneNumber == phone);
                if (superAdmin != null)
                {
                    await _context.SaveChangesAsync();
                    return Ok(new
                    {
                        success = true,
                        data = new
                        {
                            token = GenerateJwt(superAdmin),
                            role = "SuperAdmin",
                            fullName = superAdmin.FullName,
                            adminId = superAdmin.Id,
                            displayRole = string.IsNullOrWhiteSpace(superAdmin.Name) ? "SuperAdmin" : superAdmin.Name,
                        }
                    });
                }

                // Check merchants — merchant dashboard login
                var merchant = await _context.Merchants.FirstOrDefaultAsync(m => m.PhoneNumber == phone);
                if (merchant != null)
                {
                    await _context.SaveChangesAsync();
                    return Ok(new
                    {
                        success = true,
                        data = new
                        {
                            token = GenerateJwt(merchant),
                            role = "Merchant",
                            storeName = merchant.StoreName,
                            merchantId = merchant.Id,
                        }
                    });
                }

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
                        VerificationStatus = VerificationStatus.Verified,
                        IsVerified = true,
                        Role = UserRole.Retailer,
                        ReferredByUserId = referredById,
                        ReferralCode = "KAR-" + Guid.NewGuid().ToString().Substring(0, 5).ToUpper()
                    };

                    _context.Retailers.Add(retailer);
                    _context.Wallets.Add(new Wallet { UserId = retailer.Id });
                    _context.RetailerCredits.Add(new RetailerCredit { RetailerId = retailer.Id, CreditLimitIQD = 0, CreditScore = 50 });
                }
                else if (!string.IsNullOrWhiteSpace(request.FullName))
                {
                    retailer!.FullName = request.FullName;
                }

                // Closed beta policy: all retailers are auto-verified.
                retailer!.VerificationStatus = VerificationStatus.Verified;
                retailer.IsVerified = true;

                await _context.SaveChangesAsync();

                var token = GenerateJwt(retailer!);

                return Ok(new
                {
                    token,
                    isNewUser = isNew,
                    user = new
                    {
                        retailer!.Id,
                        retailer.Email,
                        retailer.FullName,
                        retailer.PhotoUrl,
                        retailer.PhoneNumber,
                        Role = retailer.Role.ToString()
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

        [HttpPost("register")]
        public async Task<IActionResult> Register([FromBody] RegisterRequest request)
        {
            var sw = Stopwatch.StartNew();
            try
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginRequest request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
                    return BadRequest(new { message = "البريد الإلكتروني وكلمة المرور مطلوبان" });

                var user = await _context.Users
                    .FirstOrDefaultAsync(u => u.Email == request.Email && u.PasswordHash == request.Password);
                if (user == null) return Unauthorized(new { message = "بيانات الدخول غير صحيحة" });

                return Ok(new { token = GenerateJwt(user), user = UserDto(user) });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("google")]
        public async Task<IActionResult> GoogleAuth([FromBody] GoogleAuthRequest request)
        {
            var sw = Stopwatch.StartNew();
            try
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
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private static string NormalisePhone(string phone)
        {
            if (string.IsNullOrWhiteSpace(phone))
                return string.Empty;

            static char MapArabicDigit(char c) => c switch
            {
                '٠' => '0', '١' => '1', '٢' => '2', '٣' => '3', '٤' => '4',
                '٥' => '5', '٦' => '6', '٧' => '7', '٨' => '8', '٩' => '9',
                _ => c
            };

            var normalized = new string(phone.Trim().Select(MapArabicDigit).ToArray());
            var digits = new string(normalized.Where(char.IsDigit).ToArray());

            // Accept common Iraqi forms: 07XXXXXXXXX, 7XXXXXXXXX, 9647XXXXXXXXX, 009647XXXXXXXXX
            if (digits.StartsWith("00964"))
                digits = digits[5..];
            else if (digits.StartsWith("964"))
                digits = digits[3..];
            else if (digits.StartsWith("0"))
                digits = digits[1..];

            if (digits.StartsWith("7") && digits.Length == 10)
                return $"+964{digits}";

            return $"+{digits}";
        }

        private string GenerateJwt(User user)
        {
            var jwtSecret = _configuration["Jwt:Secret"] ?? Environment.GetEnvironmentVariable("JWT_SECRET");
            if (string.IsNullOrWhiteSpace(jwtSecret))
                throw new InvalidOperationException("JWT secret is missing.");

            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecret));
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

        private static bool IsSupportedIraqiPhone(string phone)
        {
            return phone.StartsWith("+9647", StringComparison.Ordinal) && phone.Length == 14;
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
