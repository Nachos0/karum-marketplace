using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Linq;
using System.Threading.Tasks;
using System.Security.Claims;
using System.Diagnostics;
using System;
using Karum.Api.Data;
using Karum.Api.Hubs;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.AspNetCore.RateLimiting;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/retailers")]
    [Authorize(Roles = "Retailer")]
    public class RetailerController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly IHubContext<RealtimeHub> _hub;
        private readonly RealtimeMetricsService _metrics;
        private readonly IdempotencyService _idempotency;

        public RetailerController(KarumDbContext context, IHubContext<RealtimeHub> hub, RealtimeMetricsService metrics, IdempotencyService idempotency) { _context = context; _hub = hub; _metrics = metrics; _idempotency = idempotency; }

        [HttpGet("me")]
        public async Task<IActionResult> GetMe()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();
                if (!IsRetailer()) return Forbid();

                var retailer = await _context.Retailers
                    .Include(r => r.NeighborhoodZone)
                    .FirstOrDefaultAsync(r => r.Id == retailerId);

                if (retailer == null) return NotFound(new { success = false, message = "البقال غير موجود" });

                var pointsRecord = await _context.RetailerPoints
                    .FirstOrDefaultAsync(p => p.RetailerId == retailerId);
                var pointsBalance = pointsRecord?.Balance ?? 0;
                var nextRewardThreshold = pointsRecord?.NextRewardThreshold ?? 500;
                var pointsToNextReward = Math.Max(0, nextRewardThreshold - (pointsBalance % nextRewardThreshold));

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        retailer.Id,
                        retailer.FullName,
                        shopName = retailer.StoreName,
                        retailer.PhoneNumber,
                        retailer.PhotoUrl,
                        retailer.Address,
                        neighborhoodZoneId = retailer.NeighborhoodZoneId,
                        neighborhoodZoneName = retailer.NeighborhoodZone != null ? retailer.NeighborhoodZone.NeighborhoodName : "",
                        retailer.City,
                        verificationStatus = retailer.VerificationStatus.ToString(),
                        retailer.IsVerified,
                        retailer.ReputationScore,
                        retailer.TotalOrdersCompleted,
                        retailer.Email,
                        pointsBalance,
                        pointsToNextReward,
                        nextRewardThreshold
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

        [HttpPatch("me")]
        public async Task<IActionResult> UpdateMe([FromBody] UpdateRetailerMeDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();
                if (!IsRetailer()) return Forbid();

                var retailer = await _context.Retailers.FirstOrDefaultAsync(r => r.Id == retailerId);
                if (retailer == null) return NotFound(new { success = false, message = "البقال غير موجود" });

                if (!string.IsNullOrWhiteSpace(request.FullName))
                    retailer.FullName = request.FullName.Trim();

                if (!string.IsNullOrWhiteSpace(request.ShopName))
                    retailer.StoreName = request.ShopName.Trim();

                if (!string.IsNullOrWhiteSpace(request.City))
                    retailer.City = request.City.Trim();

                if (!string.IsNullOrWhiteSpace(request.Address))
                    retailer.Address = request.Address.Trim();

                if (!string.IsNullOrWhiteSpace(request.PhoneNumber))
                    retailer.PhoneNumber = request.PhoneNumber.Trim();

                if (request.NeighborhoodZoneId.HasValue)
                {
                    var zoneId = request.NeighborhoodZoneId.Value;
                    var exists = await _context.DeliveryZones.AnyAsync(z => z.Id == zoneId && z.IsActive);
                    if (!exists)
                        return BadRequest(new { success = false, message = "المنطقة المختارة غير صالحة" });
                    retailer.NeighborhoodZoneId = zoneId;
                }
                else if (!retailer.NeighborhoodZoneId.HasValue && !string.IsNullOrWhiteSpace(request.City))
                {
                    var autoZoneId = await _context.DeliveryZones
                        .Where(z => z.IsActive && z.CityName == request.City.Trim())
                        .OrderBy(z => z.Id)
                        .Select(z => (int?)z.Id)
                        .FirstOrDefaultAsync();
                    retailer.NeighborhoodZoneId = autoZoneId;
                }

                retailer.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        retailer.Id,
                        retailer.FullName,
                        shopName = retailer.StoreName,
                        retailer.PhoneNumber,
                        retailer.PhotoUrl,
                        retailer.Address,
                        neighborhoodZoneId = retailer.NeighborhoodZoneId,
                        retailer.City,
                    },
                    message = "تم تحديث البيانات"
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

        [HttpGet("me/stats")]
        public async Task<IActionResult> GetStats()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();
                if (!IsRetailer()) return Forbid();

                var now = DateTime.UtcNow;
                var monthStart = new DateTime(now.Year, now.Month, 1, 0, 0, 0, DateTimeKind.Utc);
                var lastMonthStart = monthStart.AddMonths(-1);

                var thisMonthOrders = await _context.Orders.CountAsync(o =>
                    o.RetailerId == retailerId && o.OrderDate >= monthStart);
                var lastMonthOrders = await _context.Orders.CountAsync(o =>
                    o.RetailerId == retailerId && o.OrderDate >= lastMonthStart && o.OrderDate < monthStart);

                string trend;
                if (lastMonthOrders == 0)
                    trend = thisMonthOrders > 0 ? "جديد هذا الشهر" : "لا توجد طلبات بعد";
                else
                {
                    var pct = (int)Math.Round((double)(thisMonthOrders - lastMonthOrders) / lastMonthOrders * 100);
                    trend = pct >= 0 ? $"بزيادة {pct}٪" : $"بانخفاض {Math.Abs(pct)}٪";
                }

                var pointsRecord = await _context.RetailerPoints.FirstOrDefaultAsync(p => p.RetailerId == retailerId);
                var totalPointsBalance = pointsRecord?.Balance ?? 0;

                string loyaltyTier;
                if (totalPointsBalance >= 5000) loyaltyTier = "بلاتيني";
                else if (totalPointsBalance >= 2000) loyaltyTier = "ذهبي";
                else if (totalPointsBalance >= 500) loyaltyTier = "فضي";
                else loyaltyTier = "برونزي";

                var totalSavingsIQD = await _context.Orders
                    .Where(o => o.RetailerId == retailerId && o.Status == OrderStatus.Delivered)
                    .SumAsync(o => (decimal?)(o.TotalAmountIQD - o.FinalTotalIQD)) ?? 0m;

                var totalSpendingIQD = await _context.Orders
                    .Where(o => o.RetailerId == retailerId && o.Status == OrderStatus.Delivered)
                    .SumAsync(o => (decimal?)o.FinalTotalIQD) ?? 0m;

                var thisMonthDistributors = await _context.Orders
                    .Where(o => o.RetailerId == retailerId && o.OrderDate >= monthStart)
                    .Select(o => o.MerchantId)
                    .Distinct()
                    .CountAsync();

                var thisMonthProducts = await _context.OrderItems
                    .Where(i => i.Order.RetailerId == retailerId && i.Order.OrderDate >= monthStart)
                    .Select(i => i.ProductId)
                    .Distinct()
                    .CountAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        thisMonthOrders,
                        thisMonthOrdersTrend = trend,
                        totalPointsBalance,
                        loyaltyTier,
                        totalSavingsIQD = Math.Max(0, totalSavingsIQD),
                        totalSpendingIQD = Math.Max(0, totalSpendingIQD),
                        thisMonthDistributors,
                        thisMonthProducts
                    }
                });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpGet("me/credit")]
        public async Task<IActionResult> GetCredit()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();
                if (!IsRetailer()) return Forbid();

                var credit = await _context.RetailerCredits
                    .FirstOrDefaultAsync(c => c.RetailerId == retailerId);

                if (credit == null)
                    return NotFound(new { success = false, message = "حساب الائتمان غير موجود" });

                var upcoming = await _context.RepaymentSchedules
                    .Where(r => r.RetailerId == retailerId && r.Status == RepaymentStatus.Pending && r.DueDate > DateTime.UtcNow)
                    .OrderBy(r => r.DueDate)
                    .Select(r => new { r.Id, r.DueDate, r.AmountIQD, Status = r.Status.ToString() })
                    .ToListAsync();

                var overdue = await _context.RepaymentSchedules
                    .Where(r => r.RetailerId == retailerId && r.Status == RepaymentStatus.Overdue)
                    .OrderBy(r => r.DueDate)
                    .Select(r => new { r.Id, r.DueDate, r.AmountIQD, Status = r.Status.ToString() })
                    .ToListAsync();

                var recentTx = await _context.CreditTransactions
                    .Where(t => t.RetailerId == retailerId)
                    .OrderByDescending(t => t.CreatedAt)
                    .Take(10)
                    .Select(t => new { t.Id, t.Type, t.AmountIQD, t.BalanceAfterIQD, t.CreatedAt, t.Notes })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        credit.CreditLimitIQD,
                        credit.UsedCreditIQD,
                        credit.AvailableCreditIQD,
                        credit.CreditScore,
                        upcomingRepayments = upcoming,
                        overdueRepayments = overdue,
                        recentTransactions = recentTx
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

        [HttpPost("me/credit/repay")]
        public async Task<IActionResult> RepayCredit([FromBody] RepayDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();
                if (!IsRetailer()) return Forbid();

                var schedule = await _context.RepaymentSchedules
                    .FirstOrDefaultAsync(r => r.Id == request.RepaymentScheduleId && r.RetailerId == retailerId);
                if (schedule == null)
                    return NotFound(new { success = false, message = "جدول السداد غير موجود" });

                var credit = await _context.RetailerCredits
                    .FirstOrDefaultAsync(c => c.RetailerId == retailerId);
                if (credit == null)
                    return BadRequest(new { success = false, message = "حساب الائتمان غير موجود" });

                schedule.Status = RepaymentStatus.Paid;
                schedule.PaidAt = DateTime.UtcNow;

                credit.UsedCreditIQD = Math.Max(0, credit.UsedCreditIQD - request.AmountIQD);
                credit.LastUpdatedAt = DateTime.UtcNow;

                var overdueCount = await _context.RepaymentSchedules
                    .CountAsync(r => r.RetailerId == retailerId && r.Status == RepaymentStatus.Overdue);
                var totalRepayments = await _context.RepaymentSchedules
                    .CountAsync(r => r.RetailerId == retailerId);
                if (totalRepayments > 0)
                {
                    var onTimeRate = 1.0m - ((decimal)overdueCount / totalRepayments);
                    credit.CreditScore = (int)(onTimeRate * 100);
                }

                _context.CreditTransactions.Add(new CreditTransaction
                {
                    RetailerId = retailerId,
                    OrderId = schedule.OrderId,
                    Type = CreditTransactionType.Repayment,
                    AmountIQD = request.AmountIQD,
                    BalanceAfterIQD = credit.UsedCreditIQD,
                    Notes = "سداد قسط"
                });

                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم السداد بنجاح", newUsedCreditIQD = credit.UsedCreditIQD });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("me/wallet")]
        public async Task<IActionResult> GetWallet()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var wallet = await _context.Wallets
                    .FirstOrDefaultAsync(w => w.UserId == retailerId);
                if (wallet == null)
                    return NotFound(new { success = false, message = "المحفظة غير موجودة" });

                var transactions = await _context.WalletTransactions
                    .Where(t => t.WalletId == wallet.Id)
                    .OrderByDescending(t => t.CreatedAt)
                    .Take(20)
                    .Select(t => new
                    {
                        t.Id, t.Type, t.AmountIQD, t.BalanceAfterIQD,
                        t.SourceType, t.CreatedAt, t.Notes
                    })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = new { wallet.BalanceIQD, wallet.LastUpdatedAt, transactions }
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

        [HttpGet("me/active-order")]
        public async Task<IActionResult> GetActiveOrder()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var activeStatuses = new[] { OrderStatus.Pending, OrderStatus.Accepted, OrderStatus.Preparing, OrderStatus.OutForDelivery };

                var order = await _context.Orders
                    .Include(o => o.Merchant)
                    .Where(o => o.RetailerId == retailerId && activeStatuses.Contains(o.Status))
                    .OrderByDescending(o => o.OrderDate)
                    .Select(o => new
                    {
                        o.Id,
                        o.OrderNumber,
                        Status = o.Status.ToString(),
                        o.OrderDate,
                        o.FinalTotalIQD,
                        MerchantName = o.Merchant != null ? o.Merchant.StoreName : ""
                    })
                    .FirstOrDefaultAsync();

                return Ok(new { success = true, data = order });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpGet("me/points")]
        public async Task<IActionResult> GetPoints()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var points = await _context.RetailerPoints
                    .FirstOrDefaultAsync(p => p.RetailerId == retailerId);

                var balance = points?.Balance ?? 0;
                var threshold = points?.NextRewardThreshold ?? 500;
                var pointsToNext = Math.Max(0, threshold - (balance % threshold));
                var progressPercentage = threshold > 0 ? (decimal)(balance % threshold) / threshold : 0m;

                var history = await _context.PointsTransactions
                    .Where(t => t.RetailerId == retailerId)
                    .OrderByDescending(t => t.CreatedAt)
                    .Take(20)
                    .Select(t => new
                    {
                        t.Id,
                        t.CreatedAt,
                        t.Description,
                        t.Points,
                        Type = t.Type.ToString(),
                        t.OrderId
                    })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        balance,
                        nextRewardThreshold = threshold,
                        pointsToNext,
                        progressPercentage,
                        recentHistory = history,
                        howToEarn = new[]
                        {
                            new { description = "لكل 50,000 د.ع تشتريها", pointsValue = 100, icon = "🛒" },
                            new { description = "طلبك الأول", pointsValue = 50, icon = "🎉" },
                            new { description = "دعوة صديق", pointsValue = 200, icon = "👥" }
                        }
                    }
                });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        [HttpGet("me/reorder-suggestions")]
        public async Task<IActionResult> GetReorderSuggestions()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var exchangeRate = await GetExchangeRateAsync();
                var now = DateTime.UtcNow;

                var suggestions = await _context.RetailerProductHistories
                    .Include(h => h.Product).ThenInclude(p => p!.Merchant)
                    .Where(h => h.RetailerId == retailerId && h.Product != null && h.Product.IsActive)
                    .ToListAsync();

                var result = suggestions
                    .Select(h => new
                    {
                        history = h,
                        daysSinceLast = (now - h.LastOrderedDate).TotalDays,
                        urgencyScore = h.AverageOrderIntervalDays > 0
                            ? (decimal)(now - h.LastOrderedDate).TotalDays / h.AverageOrderIntervalDays
                            : 0m
                    })
                    .Where(x => x.daysSinceLast >= (double)x.history.AverageOrderIntervalDays * 0.8)
                    .OrderByDescending(x => x.urgencyScore)
                    .Take(10)
                    .Select(x => new
                    {
                        productId = x.history.ProductId,
                        productName = x.history.Product!.NameAr,
                        merchantName = x.history.Product.Merchant?.StoreName ?? "",
                        imageUrl = x.history.Product.ImageUrl,
                        unitPriceIQD = x.history.Product.BasePriceIQD > 0
                            ? x.history.Product.BasePriceIQD
                            : x.history.Product.BasePriceUSD * exchangeRate,
                        averageQuantity = x.history.AverageQuantity,
                        daysSinceLastOrder = (int)x.daysSinceLast,
                        isOverdue = x.daysSinceLast > (double)x.history.AverageOrderIntervalDays,
                        urgencyScore = x.urgencyScore
                    })
                    .ToList();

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

        [HttpGet("me/referral")]
        public async Task<IActionResult> GetReferral()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var user = await _context.Users.FindAsync(retailerId);
                if (user == null) return NotFound();

                var rewards = await _context.ReferralRewards
                    .Include(r => r.Referred)
                    .Where(r => r.ReferrerId == retailerId)
                    .OrderByDescending(r => r.CreatedAt)
                    .ToListAsync();

                var totalReferrals = rewards.Count;
                var pendingRewards = rewards.Where(r => r.Status == RewardStatus.Pending).Sum(r => r.RewardAmountIQD);
                var creditedRewards = rewards.Where(r => r.Status == RewardStatus.Credited).Sum(r => r.RewardAmountIQD);

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        referralCode = user.ReferralCode,
                        referralLink = $"https://karum.iq/join?ref={user.ReferralCode}",
                        totalReferrals,
                        pendingRewards,
                        creditedRewards,
                        referralHistory = rewards.Select(r => new
                        {
                            r.Id,
                            referredName = r.Referred?.FullName ?? "مستخدم جديد",
                            r.RewardAmountIQD,
                            Status = r.Status.ToString(),
                            r.CreatedAt
                        })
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

        [HttpGet("/api/favorites")]
        public async Task<IActionResult> GetFavorites()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var exchangeRate = await GetExchangeRateAsync();

                var favorites = await _context.Favorites
                    .Include(f => f.Product).ThenInclude(p => p!.Merchant)
                    .Where(f => f.RetailerId == retailerId)
                    .OrderByDescending(f => f.AddedAt)
                    .ToListAsync();

                var result = favorites.Select(f => new
                {
                    f.Id,
                    f.AddedAt,
                    product = f.Product == null ? null : new
                    {
                        f.Product.Id,
                        f.Product.NameAr,
                        f.Product.ImageUrl,
                        f.Product.Category,
                        BasePriceIQD = f.Product.BasePriceIQD > 0
                            ? f.Product.BasePriceIQD
                            : f.Product.BasePriceUSD * exchangeRate,
                        Unit = f.Product.Unit.ToString(),
                        MerchantName = f.Product.Merchant?.StoreName ?? "",
                        f.Product.StockQuantity
                    }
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

        [HttpPost("/api/favorites")]
        public async Task<IActionResult> AddFavorite([FromBody] FavoriteDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var exists = await _context.Favorites
                    .AnyAsync(f => f.RetailerId == retailerId && f.ProductId == request.ProductId);
                if (exists)
                    return Ok(new { success = true, message = "المنتج موجود في المفضلة بالفعل" });

                _context.Favorites.Add(new Favorite
                {
                    RetailerId = retailerId,
                    ProductId = request.ProductId,
                    AddedAt = DateTime.UtcNow
                });
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم الإضافة للمفضلة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpDelete("/api/favorites/{productId}")]
        public async Task<IActionResult> RemoveFavorite(Guid productId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var fav = await _context.Favorites
                    .FirstOrDefaultAsync(f => f.RetailerId == retailerId && f.ProductId == productId);
                if (fav == null)
                    return NotFound(new { success = false, message = "غير موجود في المفضلة" });

                _context.Favorites.Remove(fav);
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم الحذف من المفضلة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("/api/saved-lists")]
        public async Task<IActionResult> GetSavedLists()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var lists = await _context.SavedLists
                    .Include(l => l.Items).ThenInclude(i => i.Product)
                    .Where(l => l.RetailerId == retailerId)
                    .OrderByDescending(l => l.CreatedAt)
                    .ToListAsync();

                var result = lists.Select(l => new
                {
                    l.Id,
                    l.NameAr,
                    l.CreatedAt,
                    itemCount = l.Items.Count,
                    items = l.Items.Select(i => new
                    {
                        i.Id,
                        i.ProductId,
                        i.DefaultQuantity,
                        productName = i.Product?.NameAr ?? "",
                        imageUrl = i.Product?.ImageUrl ?? ""
                    })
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

        [HttpPost("/api/saved-lists")]
        public async Task<IActionResult> CreateSavedList([FromBody] SavedListDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var list = new SavedList
                {
                    RetailerId = retailerId,
                    NameAr = request.NameAr,
                    CreatedAt = DateTime.UtcNow
                };
                _context.SavedLists.Add(list);
                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { list.Id, list.NameAr }, message = "تم إنشاء القائمة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("/api/saved-lists/{id}/items")]
        public async Task<IActionResult> AddSavedListItem(int id, [FromBody] SavedListItemDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var list = await _context.SavedLists.FirstOrDefaultAsync(l => l.Id == id && l.RetailerId == retailerId);
                if (list == null) return NotFound(new { success = false, message = "القائمة غير موجودة" });

                var existing = await _context.SavedListItems
                    .FirstOrDefaultAsync(i => i.SavedListId == id && i.ProductId == request.ProductId);
                if (existing != null)
                    existing.DefaultQuantity = request.DefaultQuantity;
                else
                    _context.SavedListItems.Add(new SavedListItem
                    {
                        SavedListId = id,
                        ProductId = request.ProductId,
                        DefaultQuantity = request.DefaultQuantity
                    });

                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم الإضافة للقائمة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpDelete("/api/saved-lists/{id}/items/{productId}")]
        public async Task<IActionResult> RemoveSavedListItem(int id, Guid productId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var list = await _context.SavedLists.FirstOrDefaultAsync(l => l.Id == id && l.RetailerId == retailerId);
                if (list == null) return NotFound();

                var item = await _context.SavedListItems
                    .FirstOrDefaultAsync(i => i.SavedListId == id && i.ProductId == productId);
                if (item != null)
                {
                    _context.SavedListItems.Remove(item);
                    await _context.SaveChangesAsync();
                }

                return Ok(new { success = true, message = "تم الحذف" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("/api/saved-lists/{id}/add-to-cart")]
        public async Task<IActionResult> SavedListToCart(int id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var list = await _context.SavedLists
                    .Include(l => l.Items).ThenInclude(i => i.Product).ThenInclude(p => p!.Merchant)
                    .FirstOrDefaultAsync(l => l.Id == id && l.RetailerId == retailerId);

                if (list == null) return NotFound(new { success = false, message = "القائمة غير موجودة" });

                var exchangeRate = await GetExchangeRateAsync();

                var grouped = list.Items
                    .Where(i => i.Product != null && i.Product.IsActive)
                    .GroupBy(i => i.Product!.MerchantId)
                    .Select(g => new
                    {
                        merchantId = g.Key,
                        merchantName = g.First().Product!.Merchant?.StoreName ?? "",
                        items = g.Select(i => new
                        {
                            productId = i.ProductId,
                            productName = i.Product!.NameAr,
                            quantity = i.DefaultQuantity,
                            unitPriceIQD = i.Product.BasePriceIQD > 0
                                ? i.Product.BasePriceIQD
                                : i.Product.BasePriceUSD * exchangeRate,
                            imageUrl = i.Product.ImageUrl
                        }).ToList()
                    }).ToList();

                return Ok(new { success = true, data = grouped });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("/api/promotions/active")]
        [AllowAnonymous]
        public async Task<IActionResult> GetActivePromotions()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var now = DateTime.UtcNow;
                var exchangeRate = await GetExchangeRateAsync();

                var promos = await _context.Promotions
                    .Include(p => p.Product).ThenInclude(p => p!.Merchant)
                    .Where(p => p.IsActive && p.StartsAt <= now && p.EndsAt >= now
                        && p.Product != null && p.Product.IsActive
                        && (p.MaxRedemptions == null || p.RedeemedCount < p.MaxRedemptions))
                    .OrderBy(p => p.EndsAt)
                    .ToListAsync();

                var result = promos.Select(p =>
                {
                    var basePriceIQD = p.Product!.BasePriceIQD > 0 ? p.Product.BasePriceIQD : p.Product.BasePriceUSD * exchangeRate;
                    var dealPriceIQD = p.DiscountType == DiscountType.Percentage
                        ? basePriceIQD * (1 - p.DiscountValue / 100)
                        : Math.Max(0, basePriceIQD - p.DiscountValue);

                    return new
                    {
                        p.Id,
                        p.ProductId,
                        merchantId = p.Product.MerchantId,
                        productName = p.Product.NameAr,
                        category = p.Product.Category,
                        unit = p.Product.Unit.ToString(),
                        imageUrl = p.Product.ImageUrl,
                        merchantName = p.Product.Merchant?.StoreName ?? "",
                        stockQuantity = p.Product.StockQuantity,
                        originalPriceIQD = basePriceIQD,
                        dealPriceIQD,
                        discountType = p.DiscountType.ToString(),
                        p.DiscountValue,
                        p.StartsAt,
                        p.EndsAt,
                        secondsRemaining = (int)(p.EndsAt - now).TotalSeconds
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

        [HttpGet("me/addresses")]
        public async Task<IActionResult> GetMyAddresses()
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var addresses = await _context.RetailerAddresses
                .Where(a => a.RetailerId == retailerId)
                .OrderByDescending(a => a.IsDefault)
                .ThenByDescending(a => a.UpdatedAt)
                .Select(a => new { a.Id, a.Label, a.City, a.AddressLine, a.ContactPhone, a.IsDefault })
                .ToListAsync();
            return Ok(new { success = true, data = addresses });
        }

        [HttpPost("me/addresses")]
        public async Task<IActionResult> CreateAddress([FromBody] UpsertRetailerAddressDto request)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            if (string.IsNullOrWhiteSpace(request.Label) || string.IsNullOrWhiteSpace(request.AddressLine))
                return BadRequest(new { success = false, message = "اسم العنوان والعنوان التفصيلي مطلوبان" });

            var hasAny = await _context.RetailerAddresses.AnyAsync(a => a.RetailerId == retailerId);
            var makeDefault = request.IsDefault || !hasAny;
            if (makeDefault)
            {
                var defaults = await _context.RetailerAddresses.Where(a => a.RetailerId == retailerId && a.IsDefault).ToListAsync();
                foreach (var d in defaults) d.IsDefault = false;
            }

            var address = new RetailerAddress
            {
                RetailerId = retailerId,
                Label = request.Label.Trim(),
                City = (request.City ?? "").Trim(),
                AddressLine = request.AddressLine.Trim(),
                ContactPhone = (request.ContactPhone ?? "").Trim(),
                IsDefault = makeDefault
            };
            _context.RetailerAddresses.Add(address);
            await _context.SaveChangesAsync();
            return Ok(new { success = true, data = address, message = "تمت إضافة العنوان" });
        }

        [HttpPatch("me/addresses/{id:guid}")]
        public async Task<IActionResult> UpdateAddress(Guid id, [FromBody] UpsertRetailerAddressDto request)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var address = await _context.RetailerAddresses.FirstOrDefaultAsync(a => a.Id == id && a.RetailerId == retailerId);
            if (address == null) return NotFound(new { success = false, message = "العنوان غير موجود" });

            if (!string.IsNullOrWhiteSpace(request.Label)) address.Label = request.Label.Trim();
            if (!string.IsNullOrWhiteSpace(request.City)) address.City = request.City.Trim();
            if (!string.IsNullOrWhiteSpace(request.AddressLine)) address.AddressLine = request.AddressLine.Trim();
            if (!string.IsNullOrWhiteSpace(request.ContactPhone)) address.ContactPhone = request.ContactPhone.Trim();
            address.UpdatedAt = DateTime.UtcNow;

            if (request.IsDefault)
            {
                var defaults = await _context.RetailerAddresses.Where(a => a.RetailerId == retailerId && a.IsDefault && a.Id != id).ToListAsync();
                foreach (var d in defaults) d.IsDefault = false;
                address.IsDefault = true;
            }

            await _context.SaveChangesAsync();
            return Ok(new { success = true, data = address, message = "تم تحديث العنوان" });
        }

        [HttpPatch("me/addresses/{id:guid}/default")]
        public async Task<IActionResult> SetDefaultAddress(Guid id)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var address = await _context.RetailerAddresses.FirstOrDefaultAsync(a => a.Id == id && a.RetailerId == retailerId);
            if (address == null) return NotFound(new { success = false, message = "العنوان غير موجود" });

            var defaults = await _context.RetailerAddresses.Where(a => a.RetailerId == retailerId && a.IsDefault && a.Id != id).ToListAsync();
            foreach (var d in defaults) d.IsDefault = false;
            address.IsDefault = true;
            address.UpdatedAt = DateTime.UtcNow;
            await _context.SaveChangesAsync();
            return Ok(new { success = true, message = "تم تعيين العنوان الافتراضي" });
        }

        [HttpDelete("me/addresses/{id:guid}")]
        public async Task<IActionResult> DeleteAddress(Guid id)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var address = await _context.RetailerAddresses.FirstOrDefaultAsync(a => a.Id == id && a.RetailerId == retailerId);
            if (address == null) return NotFound(new { success = false, message = "العنوان غير موجود" });

            var wasDefault = address.IsDefault;
            _context.RetailerAddresses.Remove(address);
            await _context.SaveChangesAsync();

            if (wasDefault)
            {
                var fallback = await _context.RetailerAddresses.Where(a => a.RetailerId == retailerId).OrderByDescending(a => a.UpdatedAt).FirstOrDefaultAsync();
                if (fallback != null)
                {
                    fallback.IsDefault = true;
                    fallback.UpdatedAt = DateTime.UtcNow;
                    await _context.SaveChangesAsync();
                }
            }
            return Ok(new { success = true, message = "تم حذف العنوان" });
        }

        [HttpGet("me/support/tickets")]
        public async Task<IActionResult> GetSupportTickets()
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var tickets = await _context.SupportTickets
                .Where(t => t.RetailerId == retailerId)
                .OrderByDescending(t => t.UpdatedAt)
                .Select(t => new
                {
                    t.Id,
                    t.Subject,
                    t.Category,
                    priority = t.Priority.ToString(),
                    status = t.Status.ToString(),
                    t.OrderId,
                    t.OrderNumber,
                    t.Source,
                    t.AssignedToAdminId,
                    t.CreatedAt,
                    t.UpdatedAt,
                    lastMessage = t.Messages
                        .Where(m => !m.IsInternalNote)
                        .OrderByDescending(m => m.CreatedAt)
                        .Select(m => m.Message)
                        .FirstOrDefault()
                })
                .ToListAsync();
            return Ok(new { success = true, data = tickets });
        }

        [HttpPost("me/support/tickets")]
        [EnableRateLimiting("support-ticket-create")]
        public async Task<IActionResult> CreateSupportTicket([FromBody] CreateSupportTicketDto request)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            if (string.IsNullOrWhiteSpace(request.Subject) || string.IsNullOrWhiteSpace(request.Message))
                return BadRequest(new { success = false, message = "عنوان التذكرة ورسالتها مطلوبان" });

            Guid? orderId = null;
            string? orderNumber = null;
            if (request.OrderId.HasValue)
            {
                var order = await _context.Orders
                    .Where(o => o.Id == request.OrderId.Value && o.RetailerId == retailerId)
                    .Select(o => new { o.Id, o.OrderNumber })
                    .FirstOrDefaultAsync();
                if (order != null)
                {
                    orderId = order.Id;
                    orderNumber = order.OrderNumber;
                }
            }

            var ticket = new SupportTicket
            {
                RetailerId = retailerId,
                Subject = request.Subject.Trim(),
                Category = string.IsNullOrWhiteSpace(request.Category)
                    ? (request.OrderId.HasValue ? "OrderIssue" : "General")
                    : request.Category.Trim(),
                Priority = Enum.TryParse<SupportTicketPriority>(request.Priority ?? "Normal", true, out var p)
                    ? p
                    : SupportTicketPriority.Normal,
                Source = string.IsNullOrWhiteSpace(request.Source) ? "HelpCenter" : request.Source.Trim(),
                OrderId = orderId,
                OrderNumber = orderNumber,
                Status = SupportTicketStatus.Open
            };
            _context.SupportTickets.Add(ticket);
            _context.SupportTicketMessages.Add(new SupportTicketMessage
            {
                Ticket = ticket,
                SenderUserId = retailerId,
                IsFromSupportAgent = false,
                Message = request.Message.Trim()
            });
            await _context.SaveChangesAsync();
            await _hub.Clients.Group("admin-support").SendAsync("ticket.created", new { ticketId = ticket.Id, retailerId, orderId, orderNumber });
            _metrics.EventPublished("ticket.created");
            await _hub.Clients.Group($"user:{retailerId}").SendAsync("ticket.updated", new { ticketId = ticket.Id });
            _metrics.EventPublished("ticket.updated");
            return Ok(new { success = true, data = new { ticket.Id }, message = "تم إنشاء التذكرة" });
        }

        [HttpGet("me/support/tickets/{id:guid}")]
        public async Task<IActionResult> GetSupportTicket(Guid id)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            var ticket = await _context.SupportTickets
                .Include(t => t.Messages)
                .FirstOrDefaultAsync(t => t.Id == id && t.RetailerId == retailerId);
            if (ticket == null) return NotFound(new { success = false, message = "التذكرة غير موجودة" });

            return Ok(new
            {
                success = true,
                data = new
                {
                    ticket.Id,
                    ticket.Subject,
                    ticket.Category,
                    priority = ticket.Priority.ToString(),
                    status = ticket.Status.ToString(),
                    ticket.OrderId,
                    ticket.OrderNumber,
                    ticket.Source,
                    ticket.AssignedToAdminId,
                    ticket.CreatedAt,
                    messages = ticket.Messages
                        .Where(m => !m.IsInternalNote)
                        .OrderBy(m => m.CreatedAt)
                        .Select(m => new { m.Id, m.Message, m.IsFromSupportAgent, m.CreatedAt })
                }
            });
        }

        [HttpPost("me/support/tickets/{id:guid}/messages")]
        [EnableRateLimiting("support-message-send")]
        public async Task<IActionResult> AddSupportTicketMessage(Guid id, [FromBody] AddSupportMessageDto request)
        {
            var retailerId = GetCurrentUserId();
            if (retailerId == Guid.Empty) return Unauthorized();
            if (string.IsNullOrWhiteSpace(request.Message))
                return BadRequest(new { success = false, message = "الرسالة مطلوبة" });
            var idemKey = Request.Headers["Idempotency-Key"].ToString();
            if (!string.IsNullOrWhiteSpace(idemKey))
            {
                var scope = $"retailer-support-msg:{retailerId}:{id}:{idemKey.Trim()}";
                if (_idempotency.IsDuplicate(scope, TimeSpan.FromSeconds(30)))
                    return Ok(new { success = true, message = "تم تجاهل إعادة الإرسال المكررة" });
            }

            var ticket = await _context.SupportTickets.FirstOrDefaultAsync(t => t.Id == id && t.RetailerId == retailerId);
            if (ticket == null) return NotFound(new { success = false, message = "التذكرة غير موجودة" });

            _context.SupportTicketMessages.Add(new SupportTicketMessage
            {
                TicketId = id,
                SenderUserId = retailerId,
                IsFromSupportAgent = false,
                Message = request.Message.Trim()
            });
            ticket.UpdatedAt = DateTime.UtcNow;
            if (ticket.Status == SupportTicketStatus.Resolved || ticket.Status == SupportTicketStatus.Closed || ticket.Status == SupportTicketStatus.WaitingCustomer)
                ticket.Status = SupportTicketStatus.InProgress;

            await _context.SaveChangesAsync();
            await _hub.Clients.Group($"ticket:{id}").SendAsync("ticket.message.created", new { ticketId = id, from = "retailer" });
            _metrics.EventPublished("ticket.message.created");
            await _hub.Clients.Group("admin-support").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString() });
            _metrics.EventPublished("ticket.updated");
            return Ok(new { success = true, message = "تم إرسال الرسالة" });
        }

        private Guid GetCurrentUserId()
        {
            var val = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            return Guid.TryParse(val, out var id) ? id : Guid.Empty;
        }

        private bool IsRetailer()
        {
            var role = User.FindFirstValue("role");
            return string.Equals(role, "Retailer", StringComparison.OrdinalIgnoreCase);
        }

        private async Task<decimal> GetExchangeRateAsync()
        {
            var rate = await _context.ExchangeRates
                .OrderByDescending(e => e.CreatedAt)
                .Select(e => (decimal?)e.USDtoIQD)
                .FirstOrDefaultAsync();
            return rate ?? 1310m;
        }
    }

    public class RepayDto
    {
        public int RepaymentScheduleId { get; set; }
        public decimal AmountIQD { get; set; }
        public string? PaymentMethod { get; set; }
    }

    public class FavoriteDto
    {
        public Guid ProductId { get; set; }
    }

    public class SavedListDto
    {
        public string NameAr { get; set; } = string.Empty;
    }

    public class SavedListItemDto
    {
        public Guid ProductId { get; set; }
        public int DefaultQuantity { get; set; } = 1;
    }

    public class UpdateRetailerMeDto
    {
        public string? FullName { get; set; }
        public string? ShopName { get; set; }
        public string? City { get; set; }
        public string? Address { get; set; }
        public string? PhoneNumber { get; set; }
        public int? NeighborhoodZoneId { get; set; }
    }

    public class UpsertRetailerAddressDto
    {
        public string? Label { get; set; }
        public string? City { get; set; }
        public string? AddressLine { get; set; }
        public string? ContactPhone { get; set; }
        public bool IsDefault { get; set; } = false;
    }

    public class CreateSupportTicketDto
    {
        public string? Subject { get; set; }
        public string? Category { get; set; }
        public string? Priority { get; set; }
        public string? Source { get; set; }
        public Guid? OrderId { get; set; }
        public string? Message { get; set; }
    }

    public class AddSupportMessageDto
    {
        public string? Message { get; set; }
    }
}
