using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Security.Claims;
using System.Diagnostics;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/admin")]
    [Authorize(Roles = "SuperAdmin")]
    public class AdminController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private const decimal CommissionRate = 0.02m;

        public AdminController(KarumDbContext context) { _context = context; }

        // ── GET /api/admin/overview ──────────────────────────────────────────────
        [HttpGet("overview")]
        public async Task<IActionResult> GetOverview()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var now = DateTime.UtcNow;
                var todayStart = now.Date;

                var allOrders = await _context.Orders.ToListAsync();
                var activeOrders = allOrders.Count(o =>
                    o.Status is OrderStatus.Pending or OrderStatus.Accepted or OrderStatus.Preparing or OrderStatus.OutForDelivery);

                var deliveredOrders = allOrders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var gmv = deliveredOrders.Sum(o => o.FinalTotalIQD);
                var commission = gmv * CommissionRate;

                var newUsersToday = await _context.Users.CountAsync(u => u.CreatedAt >= todayStart);
                var newOrdersToday = allOrders.Count(o => o.OrderDate >= todayStart);

                var totalMerchants = await _context.Merchants.CountAsync(m => m.IsActive);
                var totalRetailers = await _context.Retailers.CountAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        gmvIQD = gmv,
                        commissionEarnedIQD = commission,
                        activeOrders,
                        newUsersToday,
                        newOrdersToday,
                        totalMerchants,
                        totalRetailers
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

        // ── GET /api/admin/merchants ─────────────────────────────────────────────
        [HttpGet("merchants")]
        public async Task<IActionResult> GetMerchants([FromQuery] string? verificationStatus = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Merchants.AsQueryable();

                if (!string.IsNullOrEmpty(verificationStatus) &&
                    Enum.TryParse<VerificationStatus>(verificationStatus, true, out var vs))
                    query = query.Where(m => m.VerificationStatus == vs);

                var merchants = await query
                    .Select(m => new
                    {
                        m.Id, m.FullName, m.StoreName, m.Email, m.PhoneNumber,
                        m.LogoUrl, m.City, m.IsActive,
                        VerificationStatus = m.VerificationStatus.ToString(),
                        m.VerifiedAt, m.CreatedAt,
                        licenseDocumentUrl = m.VerificationDocUrl
                    })
                    .OrderByDescending(m => m.CreatedAt)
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

        // ── PATCH /api/admin/merchants/{id}/verify ───────────────────────────────
        [HttpPatch("merchants/{id}/verify")]
        public async Task<IActionResult> VerifyMerchant(Guid id, [FromBody] VerifyMerchantDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchant = await _context.Merchants.FindAsync(id);
                if (merchant == null) return NotFound(new { success = false, message = "التاجر غير موجود" });

                if (!Enum.TryParse<VerificationStatus>(request.Status, true, out var status))
                    return BadRequest(new { success = false, message = "الحالة غير صحيحة" });

                merchant.VerificationStatus = status;
                if (status == VerificationStatus.Verified || status == VerificationStatus.Premium)
                    merchant.VerifiedAt = DateTime.UtcNow;

                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم تحديث حالة التحقق" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── PATCH /api/admin/merchants/{id}/deactivate ───────────────────────────
        [HttpPatch("merchants/{id}/deactivate")]
        public async Task<IActionResult> DeactivateMerchant(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchant = await _context.Merchants.FindAsync(id);
                if (merchant == null) return NotFound();

                merchant.IsActive = !merchant.IsActive;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, isActive = merchant.IsActive });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/retailers ─────────────────────────────────────────────
        [HttpGet("retailers")]
        public async Task<IActionResult> GetRetailers()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailers = await _context.Retailers
                    .OrderByDescending(r => r.CreatedAt)
                    .ToListAsync();

                var creditMap = await _context.RetailerCredits
                    .ToDictionaryAsync(c => c.RetailerId, c => c);

                var result = retailers.Select(r => {
                    creditMap.TryGetValue(r.Id, out var credit);
                    return new
                    {
                        r.Id, r.FullName, r.StoreName, r.PhoneNumber,
                        r.City, r.ReputationScore, r.TotalOrdersCompleted,
                        r.DisputeCount, r.OnTimePaymentRate, r.CreatedAt,
                        VerificationStatus = r.VerificationStatus.ToString(),
                        creditLimitIQD = credit?.CreditLimitIQD ?? 0m,
                        creditUsedIQD = credit?.UsedCreditIQD ?? 0m
                    };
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

        // ── PATCH /api/admin/retailers/{id}/credit-limit ────────────────────────
        [HttpPatch("retailers/{id}/credit-limit")]
        public async Task<IActionResult> UpdateCreditLimit(Guid id, [FromBody] CreditLimitDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var credit = await _context.RetailerCredits.FirstOrDefaultAsync(c => c.RetailerId == id);
                if (credit == null)
                {
                    credit = new RetailerCredit
                    {
                        RetailerId = id,
                        CreditLimitIQD = request.NewLimitIQD,
                        CreditScore = 50
                    };
                    _context.RetailerCredits.Add(credit);
                }
                else
                {
                    credit.CreditLimitIQD = request.NewLimitIQD;
                    credit.LastUpdatedAt = DateTime.UtcNow;
                }

                await _context.SaveChangesAsync();

                return Ok(new
                {
                    success = true,
                    message = "تم تحديث حد الائتمان",
                    data = new { credit.RetailerId, credit.CreditLimitIQD }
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

        // ── GET /api/admin/disputes ──────────────────────────────────────────────
        [HttpGet("disputes")]
        public async Task<IActionResult> GetDisputes([FromQuery] string? status = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Disputes
                    .Include(d => d.Order).ThenInclude(o => o != null ? o.Merchant : null)
                    .Include(d => d.Order).ThenInclude(o => o != null ? o.Retailer : null)
                    .Include(d => d.RaisedByUser)
                    .AsQueryable();

                if (!string.IsNullOrEmpty(status) && Enum.TryParse<DisputeStatus>(status, true, out var ds))
                    query = query.Where(d => d.Status == ds);

                var disputes = await query
                    .OrderByDescending(d => d.Id)
                    .Select(d => new
                    {
                        d.Id,
                        d.OrderId,
                        Type = d.Type.ToString(),
                        d.Description,
                        d.PhotoUrl,
                        Status = d.Status.ToString(),
                        d.Resolution,
                        d.ResolvedAt,
                        raisedByName = d.RaisedByUser != null ? d.RaisedByUser.FullName : "",
                        retailerName = d.Order != null && d.Order.Retailer != null ? d.Order.Retailer.StoreName : "",
                        merchantName = d.Order != null && d.Order.Merchant != null ? d.Order.Merchant.StoreName : "",
                        orderTotal = d.Order != null ? d.Order.FinalTotalIQD : 0m
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = disputes });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── PATCH /api/admin/disputes/{id}/resolve ───────────────────────────────
        [HttpPatch("disputes/{id}/resolve")]
        public async Task<IActionResult> ResolveDispute(int id, [FromBody] ResolveDisputeDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var dispute = await _context.Disputes
                    .Include(d => d.Order)
                    .FirstOrDefaultAsync(d => d.Id == id);
                if (dispute == null) return NotFound(new { success = false, message = "الشكوى غير موجودة" });

                var adminId = GetCurrentUserId();

                dispute.Status = DisputeStatus.Resolved;
                dispute.Resolution = request.Resolution;
                dispute.ResolvedAt = DateTime.UtcNow;
                dispute.ResolvedByAdminId = adminId;

                if (dispute.Order != null)
                    dispute.Order.Status = OrderStatus.Delivered;

                if (request.Action == "Refund" && request.RefundAmountIQD.HasValue && dispute.Order != null)
                {
                    var wallet = await _context.Wallets.FirstOrDefaultAsync(w => w.UserId == dispute.Order.RetailerId);
                    if (wallet != null)
                    {
                        wallet.BalanceIQD += request.RefundAmountIQD.Value;
                        wallet.LastUpdatedAt = DateTime.UtcNow;
                        _context.WalletTransactions.Add(new WalletTransaction
                        {
                            WalletId = wallet.Id,
                            Type = WalletTransactionType.Credit,
                            AmountIQD = request.RefundAmountIQD.Value,
                            BalanceAfterIQD = wallet.BalanceIQD,
                            SourceType = WalletSourceType.Refund,
                            Notes = $"استرداد للشكوى #{id}"
                        });
                    }
                }

                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم حل الشكوى" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/exchange-rate ─────────────────────────────────────────
        [HttpGet("exchange-rate")]
        public async Task<IActionResult> GetExchangeRate()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var latest = await _context.ExchangeRates
                    .Include(e => e.SetByAdmin)
                    .OrderByDescending(e => e.CreatedAt)
                    .Select(e => new
                    {
                        e.Id,
                        e.USDtoIQD,
                        e.CreatedAt,
                        setByAdminName = e.SetByAdmin != null ? e.SetByAdmin.FullName : "النظام"
                    })
                    .FirstOrDefaultAsync();

                var history = await _context.ExchangeRates
                    .OrderByDescending(e => e.CreatedAt)
                    .Take(10)
                    .Select(e => new { e.Id, e.USDtoIQD, e.CreatedAt })
                    .ToListAsync();

                return Ok(new { success = true, data = new { current = latest, history } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── POST /api/admin/exchange-rate ────────────────────────────────────────
        [HttpPost("exchange-rate")]
        public async Task<IActionResult> SetExchangeRate([FromBody] SetExchangeRateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (request.UsdToIQD <= 0)
                    return BadRequest(new { success = false, message = "سعر الصرف يجب أن يكون أكبر من صفر" });

                var adminId = GetCurrentUserId();

                var rate = new ExchangeRate
                {
                    USDtoIQD = request.UsdToIQD,
                    SetByAdminId = adminId == Guid.Empty ? null : adminId,
                    CreatedAt = DateTime.UtcNow
                };
                _context.ExchangeRates.Add(rate);

                var setting = await _context.SystemSettings.FirstOrDefaultAsync();
                if (setting == null)
                {
                    _context.SystemSettings.Add(new SystemSetting
                    {
                        CurrentExchangeRate = request.UsdToIQD,
                        LastUpdated = DateTime.UtcNow
                    });
                }
                else
                {
                    setting.CurrentExchangeRate = request.UsdToIQD;
                    setting.LastUpdated = DateTime.UtcNow;
                }

                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { rate.Id, rate.USDtoIQD }, message = "تم تحديث سعر الصرف" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/referral-rewards/pending ──────────────────────────────
        [HttpGet("referral-rewards/pending")]
        public async Task<IActionResult> GetPendingReferralRewards()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var rewards = await _context.ReferralRewards
                    .Include(r => r.Referrer)
                    .Include(r => r.Referred)
                    .Where(r => r.Status == RewardStatus.Pending)
                    .OrderBy(r => r.CreatedAt)
                    .Select(r => new
                    {
                        r.Id,
                        referrerName = r.Referrer != null ? r.Referrer.FullName : "",
                        referrerId = r.ReferrerId,
                        referredName = r.Referred != null ? r.Referred.FullName : "",
                        r.RewardAmountIQD,
                        r.TriggerOrderCount,
                        r.CreatedAt
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = rewards });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── POST /api/admin/referral-rewards/{id}/credit ─────────────────────────
        [HttpPost("referral-rewards/{id}/credit")]
        public async Task<IActionResult> CreditReferralReward(int id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var reward = await _context.ReferralRewards.FindAsync(id);
                if (reward == null) return NotFound();
                if (reward.Status != RewardStatus.Pending)
                    return BadRequest(new { success = false, message = "المكافأة ليست في حالة انتظار" });

                reward.Status = RewardStatus.Credited;

                var wallet = await _context.Wallets.FirstOrDefaultAsync(w => w.UserId == reward.ReferrerId);
                if (wallet != null)
                {
                    wallet.BalanceIQD += reward.RewardAmountIQD;
                    wallet.LastUpdatedAt = DateTime.UtcNow;
                    _context.WalletTransactions.Add(new WalletTransaction
                    {
                        WalletId = wallet.Id,
                        Type = WalletTransactionType.Credit,
                        AmountIQD = reward.RewardAmountIQD,
                        BalanceAfterIQD = wallet.BalanceIQD,
                        SourceType = WalletSourceType.Referral,
                        Notes = "مكافأة إحالة"
                    });
                }

                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم صرف المكافأة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        private Guid GetCurrentUserId()
        {
            var val = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            return Guid.TryParse(val, out var id) ? id : Guid.Empty;
        }
    }

    // ── DTOs ───────────────────────────────────────────────────────────────────
    public class VerifyMerchantDto
    {
        public string Status { get; set; } = string.Empty;
        public string? Note { get; set; }
    }

    public class CreditLimitDto
    {
        public decimal NewLimitIQD { get; set; }
        public string? Reason { get; set; }
    }

    public class ResolveDisputeDto
    {
        public string Resolution { get; set; } = string.Empty;
        public string Action { get; set; } = "Resolve";
        public decimal? RefundAmountIQD { get; set; }
    }

    public class SetExchangeRateDto
    {
        public decimal UsdToIQD { get; set; }
    }
}
