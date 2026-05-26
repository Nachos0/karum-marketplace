using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Security.Claims;
using System.Diagnostics;
using System.Text.RegularExpressions;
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
    [Route("api/admin")]
    [Authorize(Roles = "SuperAdmin")]
    public class AdminController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly IHubContext<RealtimeHub> _hub;
        private readonly RealtimeMetricsService _metrics;
        private readonly IdempotencyService _idempotency;
        private readonly IConfiguration _configuration;
        private const decimal CommissionRate = 0.02m;
        private static readonly HashSet<string> ReservedCatalogSlugs = new(StringComparer.OrdinalIgnoreCase)
        {
            "api", "admin", "catalog", "order", "orders", "m", "merchant", "merchants", "login", "register", "settings", "support"
        };

        public AdminController(KarumDbContext context, IHubContext<RealtimeHub> hub, RealtimeMetricsService metrics, IdempotencyService idempotency, IConfiguration configuration)
        {
            _context = context;
            _hub = hub;
            _metrics = metrics;
            _idempotency = idempotency;
            _configuration = configuration;
        }

        // ── GET /api/admin/overview?period= ──────────────────────────────────────
        [HttpGet("overview")]
        public async Task<IActionResult> GetOverview([FromQuery] string period = "30d")
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var now = DateTime.UtcNow;
                var (start, prevStart) = PeriodBounds(now, period);

                var allOrders = await _context.Orders
                    .Include(o => o.Merchant)
                    .ToListAsync();

                var periodOrders = allOrders.Where(o => o.OrderDate >= start).ToList();
                var prevOrders   = allOrders.Where(o => o.OrderDate >= prevStart && o.OrderDate < start).ToList();

                var delivered   = periodOrders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var prevDelivered = prevOrders.Where(o => o.Status == OrderStatus.Delivered).ToList();

                var gmv      = delivered.Sum(o => o.FinalTotalIQD);
                var prevGmv  = prevDelivered.Sum(o => o.FinalTotalIQD);
                var comm     = gmv * CommissionRate;
                var prevComm = prevGmv * CommissionRate;

                static decimal Trend(decimal cur, decimal prev) =>
                    prev == 0 ? 0 : Math.Round((cur - prev) / prev * 100, 1);

                // Active merchants/retailers in period
                var merchantIds  = periodOrders.Select(o => o.MerchantId).Distinct().Count();
                var retailerIds  = periodOrders.Select(o => o.RetailerId).Distinct().Count();
                var prevMerchIds = prevOrders.Select(o => o.MerchantId).Distinct().Count();
                var prevRetIds   = prevOrders.Select(o => o.RetailerId).Distinct().Count();

                // GMV by day
                var days = (int)(now - start).TotalDays + 1;
                var gmvByDay = Enumerable.Range(0, days).Select(i =>
                {
                    var d = start.AddDays(i).Date;
                    var cur  = periodOrders.Where(o => o.Status == OrderStatus.Delivered && o.OrderDate.Date == d).Sum(o => o.FinalTotalIQD);
                    var prev = prevDelivered.Where(o => o.OrderDate.Date == prevStart.AddDays(i).Date).Sum(o => o.FinalTotalIQD);
                    return new { date = d.ToString("MM-dd"), currentIQD = cur, previousIQD = prev };
                }).ToList();

                // Order distribution
                var statusGroups = allOrders
                    .GroupBy(o => o.Status.ToString())
                    .Select(g => new { status = g.Key, count = g.Count() })
                    .ToList();
                var totalAllOrders = allOrders.Count;
                var orderDistribution = statusGroups.Select(g => new
                {
                    g.status,
                    g.count,
                    percentage = totalAllOrders > 0 ? Math.Round((decimal)g.count / totalAllOrders * 100) : 0
                }).OrderByDescending(g => g.count).ToList();

                // Top merchants by GMV in period
                var topMerchants = delivered
                    .GroupBy(o => o.MerchantId)
                    .Select(g =>
                    {
                        var merchant = allOrders.First(o => o.MerchantId == g.Key).Merchant;
                        var vol  = g.Sum(o => o.FinalTotalIQD);
                        var name = merchant?.StoreName ?? "—";
                        return new
                        {
                            id = g.Key,
                            storeName = name,
                            avatarInitials = name.Length > 0 ? name.Substring(0, 1) : "؟",
                            city = merchant?.City ?? "—",
                            sector = "—",
                            totalOrders = g.Count(),
                            totalVolumeIQD = vol,
                            commissionIQD = vol * CommissionRate
                        };
                    })
                    .OrderByDescending(m => m.totalVolumeIQD)
                    .Take(5)
                    .ToList();

                // Todo items
                var pendingVerifications  = await _context.Merchants.CountAsync(m => m.VerificationStatus == VerificationStatus.Pending);
                var oldestVerif = await _context.Merchants
                    .Where(m => m.VerificationStatus == VerificationStatus.Pending)
                    .OrderBy(m => m.CreatedAt)
                    .Select(m => (DateTime?)m.CreatedAt)
                    .FirstOrDefaultAsync();
                var oldestVerifDays = oldestVerif.HasValue ? (int)(now - oldestVerif.Value).TotalDays : 0;

                var activeDisputes    = await _context.Disputes.CountAsync(d => d.Status == DisputeStatus.Open || d.Status == DisputeStatus.UnderReview);
                var slaHours = 24;
                var openDisputes = await _context.Disputes
                    .Include(d => d.Order)
                    .Where(d => d.Status == DisputeStatus.Open || d.Status == DisputeStatus.UnderReview)
                    .ToListAsync();
                var slaBreached = openDisputes.Count(d => d.Order != null && (now - d.Order.CreatedAt).TotalHours > slaHours);

                var pendingProducts   = await _context.Products.CountAsync(p => !p.IsActive);
                var pendingProductMerchants = await _context.Products
                    .Where(p => !p.IsActive)
                    .Select(p => p.MerchantId).Distinct().CountAsync();

                var exchangeRate = await _context.SystemSettings.Select(s => s.CurrentExchangeRate).FirstOrDefaultAsync();
                var exchangeUpdatedAt = await _context.SystemSettings.Select(s => (DateTime?)s.LastUpdated).FirstOrDefaultAsync();

                var scheduledCount  = await _context.Orders.CountAsync(o => o.PaymentMethod == PaymentMethod.Credit && o.PaymentStatus == PaymentStatus.Pending && o.Status == OrderStatus.Delivered);
                var scheduledTotal  = await _context.Orders.Where(o => o.PaymentMethod == PaymentMethod.Credit && o.PaymentStatus == PaymentStatus.Pending && o.Status == OrderStatus.Delivered).SumAsync(o => o.FinalTotalIQD);

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        kpis = new
                        {
                            totalGMV = gmv,
                            gmvTrend = Trend(gmv, prevGmv),
                            totalCommission = comm,
                            commissionTrend = Trend(comm, prevComm),
                            totalOrders = periodOrders.Count,
                            ordersTrend = Trend(periodOrders.Count, prevOrders.Count),
                            activeMerchants = merchantIds,
                            merchantsTrend = merchantIds - prevMerchIds,
                            activeRetailers = retailerIds,
                            retailersTrend = retailerIds - prevRetIds
                        },
                        gmvByDay,
                        orderDistribution,
                        topMerchants,
                        todoItems = new
                        {
                            pendingMerchantVerifications = pendingVerifications,
                            oldestVerificationDays = oldestVerifDays,
                            activeDisputes,
                            slaBreachedDisputes = slaBreached,
                            pendingProductApprovals = pendingProducts,
                            pendingProductMerchants,
                            scheduledPaymentsCount = scheduledCount,
                            scheduledPaymentsTotal = scheduledTotal,
                            exchangeRate,
                            exchangeRateUpdatedAt = exchangeUpdatedAt
                        }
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

        // ── GET /api/admin/counts ────────────────────────────────────────────────
        [HttpGet("counts")]
        public async Task<IActionResult> GetCounts()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var pendingOrders          = await _context.Orders.CountAsync(o => o.Status == OrderStatus.Pending);
                var activeDisputes         = await _context.Disputes.CountAsync(d => d.Status == DisputeStatus.Open || d.Status == DisputeStatus.UnderReview);
                var pendingVerifications   = await _context.Merchants.CountAsync(m => m.VerificationStatus == VerificationStatus.Pending);
                var pendingRetailers       = await _context.Retailers.CountAsync(r => r.VerificationStatus == VerificationStatus.Pending);
                var pendingProducts        = await _context.Products.CountAsync(p => !p.IsActive);
                var activeSupportTickets   = await _context.SupportTickets.CountAsync(t =>
                    t.Status == SupportTicketStatus.Open || t.Status == SupportTicketStatus.InProgress || t.Status == SupportTicketStatus.WaitingCustomer);

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        pendingOrders,
                        activeDisputes,
                        activeSupportTickets,
                        pendingMerchantVerifications = pendingVerifications,
                        pendingRetailers,
                        pendingProducts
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

        // ── GET /api/admin/orders ────────────────────────────────────────────────
        [HttpGet("orders")]
        public async Task<IActionResult> GetOrders(
            [FromQuery] string? status = null,
            [FromQuery] Guid? merchantId = null,
            [FromQuery] Guid? retailerId = null,
            [FromQuery] string? search = null,
            [FromQuery] int page = 1,
            [FromQuery] int pageSize = 30)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Orders
                    .Include(o => o.Merchant)
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems)
                    .AsQueryable();

                if (!string.IsNullOrEmpty(status) && Enum.TryParse<OrderStatus>(status, true, out var os))
                    query = query.Where(o => o.Status == os);
                if (merchantId.HasValue)
                    query = query.Where(o => o.MerchantId == merchantId.Value);
                if (retailerId.HasValue)
                    query = query.Where(o => o.RetailerId == retailerId.Value);
                if (!string.IsNullOrEmpty(search))
                    query = query.Where(o => o.OrderNumber.Contains(search) ||
                        (o.Merchant != null && o.Merchant.StoreName.Contains(search)) ||
                        (o.Retailer != null && o.Retailer.StoreName.Contains(search)));

                var total = await query.CountAsync();
                var orders = await query
                    .OrderByDescending(o => o.OrderDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .Select(o => new
                    {
                        o.Id,
                        o.OrderNumber,
                        o.OrderDate,
                        o.FinalTotalIQD,
                        Status = o.Status.ToString(),
                        PaymentMethod = o.PaymentMethod.ToString(),
                        PaymentStatus = o.PaymentStatus.ToString(),
                        merchantName = o.Merchant != null ? o.Merchant.StoreName : "—",
                        merchantId = o.MerchantId,
                        retailerName = o.Retailer != null ? o.Retailer.StoreName : "—",
                        retailerId = o.RetailerId,
                        itemCount = o.OrderItems.Count
                    })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = orders,
                    pagination = new { total, page, pageSize, pages = (int)Math.Ceiling((double)total / pageSize) }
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

        // ── GET /api/admin/orders/{id} ───────────────────────────────────────────
        [HttpGet("orders/{id:guid}")]
        public async Task<IActionResult> GetOrder(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var order = await _context.Orders
                    .Include(o => o.Merchant)
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems).ThenInclude(i => i.Product)
                    .Include(o => o.DeliveryZone)
                    .FirstOrDefaultAsync(o => o.Id == id);

                if (order == null) return NotFound(new { success = false, message = "الطلب غير موجود" });

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        order.Id,
                        order.OrderNumber,
                        order.OrderDate,
                        order.FinalTotalIQD,
                        order.TotalAmountIQD,
                        Status = order.Status.ToString(),
                        PaymentMethod = order.PaymentMethod.ToString(),
                        PaymentStatus = order.PaymentStatus.ToString(),
                        order.DeliveryAddress,
                        order.Notes,
                        order.CancellationReason,
                        merchantName = order.Merchant?.StoreName ?? "—",
                        merchantPhone = order.Merchant?.PhoneNumber ?? "—",
                        retailerName = order.Retailer?.StoreName ?? "—",
                        retailerPhone = order.Retailer?.PhoneNumber ?? "—",
                        items = order.OrderItems.Select(i => new
                        {
                            i.Id,
                            productName = !string.IsNullOrWhiteSpace(i.ProductName) ? i.ProductName : (i.Product != null ? i.Product.NameAr : "—"),
                            i.Quantity,
                            i.UnitPriceIQD,
                            i.SubtotalIQD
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

        // ── PATCH /api/admin/orders/{id}/status ──────────────────────────────────
        [HttpPatch("orders/{id:guid}/status")]
        public async Task<IActionResult> ForceOrderStatus(Guid id, [FromBody] ForceStatusDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var order = await _context.Orders.FindAsync(id);
                if (order == null) return NotFound(new { success = false });

                if (!Enum.TryParse<OrderStatus>(request.Status, true, out var newStatus))
                    return BadRequest(new { success = false, message = "حالة غير صحيحة" });

                order.Status = newStatus;
                order.StatusUpdatedAt = DateTime.UtcNow;
                if (!string.IsNullOrEmpty(request.Reason))
                    order.CancellationReason = request.Reason;

                await _context.SaveChangesAsync();
                await _hub.Clients.Group($"user:{order.RetailerId}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = newStatus.ToString() });
                _metrics.EventPublished("order.updated");
                await _hub.Clients.Group($"user:{order.MerchantId}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = newStatus.ToString() });
                _metrics.EventPublished("order.updated");
                return Ok(new { success = true, message = "تم تحديث حالة الطلب" });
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
        public async Task<IActionResult> GetMerchants([FromQuery] string? verificationStatus = null, [FromQuery] string? search = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Merchants.AsQueryable();

                if (!string.IsNullOrEmpty(verificationStatus) &&
                    Enum.TryParse<VerificationStatus>(verificationStatus, true, out var vs))
                    query = query.Where(m => m.VerificationStatus == vs);
                if (!string.IsNullOrEmpty(search))
                    query = query.Where(m => m.StoreName.Contains(search) || m.FullName.Contains(search));

                var merchants = await query
                    .OrderByDescending(m => m.CreatedAt)
                    .ToListAsync();

                var merchantIds = merchants.Select(m => m.Id).ToList();
                var orderStats = await _context.Orders
                    .Where(o => merchantIds.Contains(o.MerchantId))
                    .GroupBy(o => o.MerchantId)
                    .Select(g => new
                    {
                        MerchantId = g.Key,
                        OrderCount = g.Count(),
                        GMV = g.Where(o => o.Status == OrderStatus.Delivered).Sum(o => o.FinalTotalIQD)
                    })
                    .ToListAsync();

                var statsMap = orderStats.ToDictionary(s => s.MerchantId);

                var result = merchants.Select(m =>
                {
                    statsMap.TryGetValue(m.Id, out var stats);
                    var publicBase =
                        Environment.GetEnvironmentVariable("CATALOG_PUBLIC_BASE_URL")
                        ?? _configuration["Catalog:PublicBaseUrl"]
                        ?? string.Empty;
                    if (string.IsNullOrWhiteSpace(publicBase))
                        return new
                        {
                            m.Id, m.FullName, m.StoreName, m.Email, m.PhoneNumber,
                            m.LogoUrl, m.City, m.IsActive, m.IsCatalogActive,
                            m.CatalogSlug,
                            catalogUrl = string.Empty,
                            VerificationStatus = m.VerificationStatus.ToString(),
                            m.VerifiedAt, m.CreatedAt,
                            licenseDocumentUrl = m.VerificationDocUrl,
                            orderCount = stats?.OrderCount ?? 0,
                            totalVolumeIQD = stats?.GMV ?? 0m
                        };
                    publicBase = publicBase.TrimEnd('/');
                    var catalogUrl = string.IsNullOrWhiteSpace(m.CatalogSlug)
                        ? string.Empty
                        : $"{publicBase}/m/{Uri.EscapeDataString(m.CatalogSlug)}";
                    return new
                    {
                        m.Id, m.FullName, m.StoreName, m.Email, m.PhoneNumber,
                        m.LogoUrl, m.City, m.IsActive, m.IsCatalogActive,
                        m.CatalogSlug,
                        catalogUrl,
                        VerificationStatus = m.VerificationStatus.ToString(),
                        m.VerifiedAt, m.CreatedAt,
                        licenseDocumentUrl = m.VerificationDocUrl,
                        orderCount = stats?.OrderCount ?? 0,
                        totalVolumeIQD = stats?.GMV ?? 0m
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

        // ── POST /api/admin/merchants ────────────────────────────────────────────
        [HttpPost("merchants")]
        public async Task<IActionResult> CreateMerchant([FromBody] CreateMerchantDto dto)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var phone = dto.PhoneNumber.Trim();
                if (phone.StartsWith("07")) phone = "+964" + phone[1..];
                if (phone.StartsWith("964") && !phone.StartsWith("+")) phone = "+" + phone;
                if (!phone.StartsWith("+")) phone = "+964" + phone;

                if (await _context.Merchants.AnyAsync(m => m.PhoneNumber == phone))
                    return BadRequest(new { success = false, message = "رقم الهاتف مسجّل مسبقاً" });

                var merchant = new Merchant
                {
                    FullName           = dto.FullName,
                    StoreName          = dto.StoreName,
                    PhoneNumber        = phone,
                    Email              = $"{phone.Replace("+", "")}@karum.phone",
                    City               = dto.City ?? string.Empty,
                    VerificationStatus = VerificationStatus.Pending,
                    IsActive           = true,
                    CreatedAt          = DateTime.UtcNow,
                    CatalogMode        = MerchantCatalogMode.Private,
                    IsCatalogActive    = true
                };
                merchant.CatalogSlug = await GenerateUniqueCatalogSlugAsync(merchant.StoreName);
                _context.Merchants.Add(merchant);
                await _context.SaveChangesAsync();
                return Ok(new { success = true, data = new { merchant.Id, merchant.StoreName, merchant.PhoneNumber } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        // ── GET /api/admin/retailers ─────────────────────────────────────────────
        [HttpGet("retailers")]
        public async Task<IActionResult> GetRetailers([FromQuery] string? search = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Retailers.AsQueryable();
                if (!string.IsNullOrEmpty(search))
                    query = query.Where(r => r.StoreName.Contains(search) || r.FullName.Contains(search));

                var retailers = await query.OrderByDescending(r => r.CreatedAt).ToListAsync();
                var creditMap = await _context.RetailerCredits.ToDictionaryAsync(c => c.RetailerId, c => c);

                var orderStats = await _context.Orders
                    .Where(o => retailers.Select(r => r.Id).Contains(o.RetailerId))
                    .GroupBy(o => o.RetailerId)
                    .Select(g => new { RetailerId = g.Key, OrderCount = g.Count(), TotalSpent = g.Where(o => o.Status == OrderStatus.Delivered).Sum(o => o.FinalTotalIQD) })
                    .ToListAsync();
                var statsMap = orderStats.ToDictionary(s => s.RetailerId);

                var result = retailers.Select(r =>
                {
                    creditMap.TryGetValue(r.Id, out var credit);
                    statsMap.TryGetValue(r.Id, out var stats);
                    return new
                    {
                        r.Id, r.FullName, r.StoreName, r.PhoneNumber,
                        r.City, r.NeighborhoodZoneId,
                        r.ReputationScore, r.TotalOrdersCompleted,
                        r.DisputeCount, r.CreatedAt,
                        VerificationStatus = r.VerificationStatus.ToString(),
                        creditLimitIQD = credit?.CreditLimitIQD ?? 0m,
                        creditUsedIQD = credit?.UsedCreditIQD ?? 0m,
                        orderCount = stats?.OrderCount ?? 0,
                        totalSpentIQD = stats?.TotalSpent ?? 0m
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

        // ── PATCH /api/admin/retailers/{id}/credit-limit ─────────────────────────
        [HttpPatch("retailers/{id}/credit-limit")]
        public async Task<IActionResult> UpdateCreditLimit(Guid id, [FromBody] CreditLimitDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var credit = await _context.RetailerCredits.FirstOrDefaultAsync(c => c.RetailerId == id);
                if (credit == null)
                {
                    credit = new RetailerCredit { RetailerId = id, CreditLimitIQD = request.NewLimitIQD, CreditScore = 50 };
                    _context.RetailerCredits.Add(credit);
                }
                else
                {
                    credit.CreditLimitIQD = request.NewLimitIQD;
                    credit.LastUpdatedAt = DateTime.UtcNow;
                }
                await _context.SaveChangesAsync();
                return Ok(new { success = true, message = "تم تحديث حد الائتمان", data = new { credit.RetailerId, credit.CreditLimitIQD } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── PATCH /api/admin/retailers/{id}/suspend ──────────────────────────────
        [HttpPatch("retailers/{id}/suspend")]
        public async Task<IActionResult> SuspendRetailer(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailer = await _context.Retailers.FindAsync(id);
                if (retailer == null) return NotFound();
                retailer.IsActive = !retailer.IsActive;
                await _context.SaveChangesAsync();
                return Ok(new { success = true, isActive = retailer.IsActive });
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
                        orderNumber = d.Order != null ? d.Order.OrderNumber : "—",
                        Type = d.Type.ToString(),
                        d.Description,
                        d.PhotoUrl,
                        Status = d.Status.ToString(),
                        d.Resolution,
                        d.ResolvedAt,
                        createdAt = d.Order != null ? d.Order.CreatedAt : DateTime.UtcNow,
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
                var dispute = await _context.Disputes.Include(d => d.Order).FirstOrDefaultAsync(d => d.Id == id);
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

        // ── GET /api/admin/products ──────────────────────────────────────────────
        [HttpGet("products")]
        public async Task<IActionResult> GetProducts([FromQuery] string? status = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 30)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Products.Include(p => p.Merchant).AsQueryable();

                query = status switch
                {
                    "pending"  => query.Where(p => !p.IsActive),
                    "active"   => query.Where(p => p.IsActive),
                    "inactive" => query.Where(p => !p.IsActive),
                    _          => query.Where(p => true)
                };

                var total = await query.CountAsync();
                var products = await query
                    .OrderByDescending(p => p.CreatedAt)
                    .Skip((page - 1) * pageSize).Take(pageSize)
                    .Select(p => new
                    {
                        p.Id, p.NameAr, p.NameEn, p.Category, p.SubCategory,
                        p.BasePriceIQD, p.StockQuantity, p.IsActive, p.IsFeatured,
                        p.ImageUrl, p.CreatedAt,
                        merchantName = p.Merchant != null ? p.Merchant.StoreName : "—",
                        merchantId = p.MerchantId
                    })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = products,
                    pagination = new { total, page, pageSize }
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

        // ── PATCH /api/admin/products/{id}/approve ───────────────────────────────
        [HttpPatch("products/{id:guid}/approve")]
        public async Task<IActionResult> ApproveProduct(Guid id, [FromBody] ApproveProductDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var product = await _context.Products.FindAsync(id);
                if (product == null) return NotFound();
                product.IsActive = request.Approved;
                await _context.SaveChangesAsync();
                return Ok(new { success = true, message = request.Approved ? "تم قبول المنتج" : "تم رفض المنتج" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/finances ──────────────────────────────────────────────
        [HttpGet("finances")]
        public async Task<IActionResult> GetFinances([FromQuery] int? month = null, [FromQuery] int? year = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var now = DateTime.UtcNow;
                var m = month ?? now.Month;
                var y = year ?? now.Year;
                var start = new DateTime(y, m, 1, 0, 0, 0, DateTimeKind.Utc);
                var end   = start.AddMonths(1);

                var delivered = await _context.Orders
                    .Where(o => o.Status == OrderStatus.Delivered && o.OrderDate >= start && o.OrderDate < end)
                    .ToListAsync();

                var gmv        = delivered.Sum(o => o.FinalTotalIQD);
                var commission = gmv * CommissionRate;
                var pending    = await _context.Orders
                    .Where(o => o.PaymentMethod == PaymentMethod.Credit && o.PaymentStatus == PaymentStatus.Pending && o.Status == OrderStatus.Delivered)
                    .SumAsync(o => o.FinalTotalIQD);

                var byDay = delivered
                    .GroupBy(o => o.OrderDate.Day)
                    .Select(g => new { day = g.Key, revenueIQD = g.Sum(o => o.FinalTotalIQD) })
                    .OrderBy(g => g.day)
                    .ToList();

                var byMerchant = await _context.Orders
                    .Include(o => o.Merchant)
                    .Where(o => o.Status == OrderStatus.Delivered && o.OrderDate >= start && o.OrderDate < end)
                    .GroupBy(o => new { o.MerchantId, StoreName = o.Merchant != null ? o.Merchant.StoreName : "—" })
                    .Select(g => new
                    {
                        merchantId = g.Key.MerchantId,
                        storeName = g.Key.StoreName,
                        gmvIQD = g.Sum(o => o.FinalTotalIQD),
                        commissionIQD = g.Sum(o => o.FinalTotalIQD) * CommissionRate,
                        orderCount = g.Count()
                    })
                    .OrderByDescending(g => g.gmvIQD)
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        month = m, year = y,
                        totalGMV = gmv,
                        totalCommission = commission,
                        pendingCollections = pending,
                        netRevenue = commission,
                        revenueByDay = byDay,
                        byMerchant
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

        // ── GET /api/admin/platform-settings ────────────────────────────────────
        [HttpGet("platform-settings")]
        public async Task<IActionResult> GetPlatformSettings()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var s = await _context.SystemSettings.FirstOrDefaultAsync()
                    ?? new SystemSetting();
                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        commissionRate = s.CommissionRate * 100,
                        minOrderIQD = s.MinOrderIQD,
                        maintenanceMode = s.MaintenanceMode,
                        exchangeRate = s.CurrentExchangeRate,
                        lastUpdated = s.LastUpdated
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

        // ── PATCH /api/admin/platform-settings ──────────────────────────────────
        [HttpPatch("platform-settings")]
        public async Task<IActionResult> UpdatePlatformSettings([FromBody] PlatformSettingsPatchDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var s = await _context.SystemSettings.FirstOrDefaultAsync();
                if (s == null) { s = new SystemSetting(); _context.SystemSettings.Add(s); }

                if (request.CommissionRate.HasValue) s.CommissionRate = request.CommissionRate.Value / 100m;
                if (request.MinOrderIQD.HasValue) s.MinOrderIQD = request.MinOrderIQD.Value;
                if (request.MaintenanceMode.HasValue) s.MaintenanceMode = request.MaintenanceMode.Value;
                s.LastUpdated = DateTime.UtcNow;

                await _context.SaveChangesAsync();
                return Ok(new { success = true, message = "تم حفظ الإعدادات" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/audit-log ─────────────────────────────────────────────
        [HttpGet("audit-log")]
        public async Task<IActionResult> GetAuditLog([FromQuery] int page = 1, [FromQuery] int pageSize = 50, [FromQuery] string? action = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var errorsQuery = _context.ErrorLogs
                    .Select(l => new
                    {
                        Id = l.Id,
                        l.Timestamp,
                        l.Method,
                        l.Endpoint,
                        ExceptionMessage = l.ExceptionMessage,
                        UserId = l.UserId,
                        l.DurationMs
                    });

                var supportQuery = _context.SupportActionLogs
                    .Select(l => new
                    {
                        Id = 100000000 + l.Id,
                        l.Timestamp,
                        Method = "SUPPORT",
                        Endpoint = $"support/{l.EntityType}/{l.Action}",
                        ExceptionMessage = l.Metadata ?? l.Action,
                        UserId = l.ActorUserId,
                        DurationMs = 0L
                    });

                var allQuery = errorsQuery.Concat(supportQuery);
                if (!string.IsNullOrEmpty(action))
                    allQuery = allQuery.Where(l => l.Endpoint.Contains(action) || l.ExceptionMessage.Contains(action));

                var total = await allQuery.CountAsync();
                var logs = await allQuery
                    .OrderByDescending(l => l.Timestamp)
                    .Skip((page - 1) * pageSize).Take(pageSize)
                    .ToListAsync();

                return Ok(new { success = true, data = logs, pagination = new { total, page, pageSize } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── GET /api/admin/team ──────────────────────────────────────────────────
        [HttpGet("team")]
        public async Task<IActionResult> GetTeam()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var team = await _context.SuperAdmins
                    .Select(a => new
                    {
                        a.Id, a.FullName, a.Email, a.PhoneNumber,
                        Role = a.Name != null && a.Name.Length > 0 ? a.Name : a.Role.ToString(),
                        a.IsActive, a.CreatedAt
                    })
                    .ToListAsync();
                return Ok(new { success = true, data = team });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── POST /api/admin/team ─────────────────────────────────────────────────
        [HttpPost("team")]
        public async Task<IActionResult> InviteTeamMember([FromBody] InviteTeamDto dto)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var phone = dto.PhoneNumber.Trim();
                if (phone.StartsWith("07")) phone = "+964" + phone[1..];
                if (phone.StartsWith("964") && !phone.StartsWith("+")) phone = "+" + phone;
                if (!phone.StartsWith("+")) phone = "+964" + phone;

                if (await _context.SuperAdmins.AnyAsync(a => a.PhoneNumber == phone))
                    return BadRequest(new { success = false, message = "رقم الهاتف مسجّل مسبقاً" });

                var member = new SuperAdmin
                {
                    FullName    = dto.FullName,
                    Name        = dto.DisplayRole ?? "SuperAdmin",
                    PhoneNumber = phone,
                    Email       = string.IsNullOrWhiteSpace(dto.Email) ? $"{phone.Replace("+", "")}@karum.iq" : dto.Email,
                    IsActive    = true,
                    CreatedAt   = DateTime.UtcNow,
                };
                _context.SuperAdmins.Add(member);
                await _context.SaveChangesAsync();
                return Ok(new { success = true, data = new { member.Id, member.FullName, member.PhoneNumber } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        // ── PATCH /api/admin/team/{id}/role ──────────────────────────────────────
        [HttpPatch("team/{id:guid}/role")]
        public async Task<IActionResult> UpdateTeamRole(Guid id, [FromBody] UpdateTeamRoleDto dto)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var member = await _context.SuperAdmins.FindAsync(id);
                if (member == null) return NotFound();
                member.Name = dto.DisplayRole;
                await _context.SaveChangesAsync();
                return Ok(new { success = true });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        // ── GET /api/admin/promotions ────────────────────────────────────────────
        [HttpGet("promotions")]
        public async Task<IActionResult> GetPromotions([FromQuery] bool? isActive = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var query = _context.Promotions.Include(p => p.Merchant).Include(p => p.Product).AsQueryable();
                if (isActive.HasValue) query = query.Where(p => p.IsActive == isActive.Value);

                var promos = await query
                    .OrderByDescending(p => p.CreatedAt)
                    .Select(p => new
                    {
                        p.Id,
                        productName = p.Product != null ? p.Product.NameAr : "—",
                        DiscountType = p.DiscountType.ToString(),
                        p.DiscountValue,
                        p.StartsAt, p.EndsAt, p.IsActive, p.RedeemedCount,
                        merchantName = p.Merchant != null ? p.Merchant.StoreName : "—",
                        merchantId = p.MerchantId
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = promos });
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
                    .Select(e => new { e.Id, e.USDtoIQD, e.CreatedAt, setByAdminName = e.SetByAdmin != null ? e.SetByAdmin.FullName : "النظام" })
                    .FirstOrDefaultAsync();

                var history = await _context.ExchangeRates
                    .OrderByDescending(e => e.CreatedAt)
                    .Take(20)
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
                var rate = new ExchangeRate { USDtoIQD = request.UsdToIQD, SetByAdminId = adminId == Guid.Empty ? null : adminId, CreatedAt = DateTime.UtcNow };
                _context.ExchangeRates.Add(rate);

                var setting = await _context.SystemSettings.FirstOrDefaultAsync();
                if (setting == null) { _context.SystemSettings.Add(new SystemSetting { CurrentExchangeRate = request.UsdToIQD, LastUpdated = DateTime.UtcNow }); }
                else { setting.CurrentExchangeRate = request.UsdToIQD; setting.LastUpdated = DateTime.UtcNow; }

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
                        referrerPhone = r.Referrer != null ? r.Referrer.PhoneNumber : "",
                        r.ReferrerId,
                        referredName = r.Referred != null ? r.Referred.FullName : "",
                        r.RewardAmountIQD,
                        r.TriggerOrderCount,
                        r.CreatedAt,
                        Status = r.Status.ToString()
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

        // ── GET /api/admin/support/tickets ──────────────────────────────────────
        [HttpGet("support/tickets")]
        public async Task<IActionResult> GetSupportTickets(
            [FromQuery] string? status = null,
            [FromQuery] bool mine = false,
            [FromQuery] string? source = null,
            [FromQuery] string? category = null,
            [FromQuery] string? priority = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var adminId = GetCurrentUserId();
                var query = _context.SupportTickets
                    .Include(t => t.Retailer)
                    .Include(t => t.AssignedToAdmin)
                    .AsQueryable();

                if (!string.IsNullOrWhiteSpace(status) && Enum.TryParse<SupportTicketStatus>(status, true, out var ts))
                    query = query.Where(t => t.Status == ts);
                if (mine && adminId != Guid.Empty)
                    query = query.Where(t => t.AssignedToAdminId == adminId);
                if (!string.IsNullOrWhiteSpace(source))
                    query = query.Where(t => t.Source == source);
                if (!string.IsNullOrWhiteSpace(category))
                    query = query.Where(t => t.Category == category);
                if (!string.IsNullOrWhiteSpace(priority) && Enum.TryParse<SupportTicketPriority>(priority, true, out var tp))
                    query = query.Where(t => t.Priority == tp);

                var tickets = await query
                    .OrderByDescending(t => t.UpdatedAt)
                    .Take(300)
                    .Select(t => new
                    {
                        t.Id,
                        t.Subject,
                        t.Category,
                        priority = t.Priority.ToString(),
                        status = t.Status.ToString(),
                        t.Source,
                        t.OrderId,
                        t.OrderNumber,
                        t.CreatedAt,
                        t.UpdatedAt,
                        retailerName = t.Retailer != null ? t.Retailer.StoreName : "",
                        retailerPhone = t.Retailer != null ? t.Retailer.PhoneNumber : "",
                        assignedToAdminId = t.AssignedToAdminId,
                        assignedToAdminName = t.AssignedToAdmin != null ? t.AssignedToAdmin.FullName : null,
                        lastMessage = t.Messages.OrderByDescending(m => m.CreatedAt).Select(m => m.Message).FirstOrDefault(),
                        messagesCount = t.Messages.Count()
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = tickets });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("support/metrics")]
        public async Task<IActionResult> GetSupportMetrics()
        {
            var ticketBase = _context.SupportTickets.Select(t => new
            {
                t.Id,
                t.CreatedAt,
                t.UpdatedAt,
                t.Status,
                FirstSupportReplyAt = t.Messages
                    .Where(m => m.IsFromSupportAgent && !m.IsInternalNote)
                    .OrderBy(m => m.CreatedAt)
                    .Select(m => (DateTime?)m.CreatedAt)
                    .FirstOrDefault()
            });

            var tickets = await ticketBase.ToListAsync();
            var firstReplyMinutes = tickets
                .Where(t => t.FirstSupportReplyAt.HasValue)
                .Select(t => (t.FirstSupportReplyAt!.Value - t.CreatedAt).TotalMinutes)
                .Where(v => v >= 0)
                .ToList();

            var resolved = tickets
                .Where(t => t.Status == SupportTicketStatus.Resolved || t.Status == SupportTicketStatus.Closed)
                .ToList();
            var resolutionHours = resolved
                .Select(t => (t.UpdatedAt - t.CreatedAt).TotalHours)
                .Where(v => v >= 0)
                .ToList();

            var reopenTicketIds = await _context.SupportActionLogs
                .Where(l => l.Action == "status-change"
                    && l.Metadata != null
                    && l.Metadata.Contains("to=InProgress")
                    && (l.Metadata.Contains("from=Resolved") || l.Metadata.Contains("from=Closed")))
                .Select(l => l.EntityId)
                .Distinct()
                .ToListAsync();

            var resolvedIds = resolved.Select(t => t.Id.ToString()).ToHashSet();
            var reopenedResolvedCount = reopenTicketIds.Count(id => resolvedIds.Contains(id));
            var reopenRate = resolved.Count == 0 ? 0 : Math.Round((double)reopenedResolvedCount / resolved.Count * 100, 2);

            return Ok(new
            {
                success = true,
                data = new
                {
                    firstResponseAvgMinutes = firstReplyMinutes.Count == 0 ? 0 : Math.Round(firstReplyMinutes.Average(), 2),
                    firstResponseSamples = firstReplyMinutes.Count,
                    resolutionAvgHours = resolutionHours.Count == 0 ? 0 : Math.Round(resolutionHours.Average(), 2),
                    resolutionSamples = resolutionHours.Count,
                    reopenRatePercent = reopenRate,
                    reopenedResolvedCount = reopenedResolvedCount,
                    activeTickets = tickets.Count(t =>
                        t.Status == SupportTicketStatus.Open
                        || t.Status == SupportTicketStatus.InProgress
                        || t.Status == SupportTicketStatus.WaitingCustomer)
                }
            });
        }

        // ── GET /api/admin/support/tickets/{id} ─────────────────────────────────
        [HttpGet("support/tickets/{id:guid}")]
        public async Task<IActionResult> GetSupportTicket(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var ticket = await _context.SupportTickets
                    .Include(t => t.Retailer)
                    .Include(t => t.AssignedToAdmin)
                    .Include(t => t.Messages)
                    .ThenInclude(m => m.SenderUser)
                    .FirstOrDefaultAsync(t => t.Id == id);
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
                        ticket.Source,
                        ticket.OrderId,
                        ticket.OrderNumber,
                        ticket.CreatedAt,
                        ticket.UpdatedAt,
                        retailerName = ticket.Retailer?.StoreName ?? "",
                        retailerPhone = ticket.Retailer?.PhoneNumber ?? "",
                        assignedToAdminId = ticket.AssignedToAdminId,
                        assignedToAdminName = ticket.AssignedToAdmin?.FullName,
                        messages = ticket.Messages.OrderBy(m => m.CreatedAt).Select(m => new
                        {
                            m.Id,
                            m.Message,
                            m.IsFromSupportAgent,
                            m.IsInternalNote,
                            m.CreatedAt,
                            senderName = m.SenderUser != null ? m.SenderUser.FullName : "—"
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

        // ── PATCH /api/admin/support/tickets/{id}/claim ─────────────────────────
        [HttpPatch("support/tickets/{id:guid}/claim")]
        public async Task<IActionResult> ClaimSupportTicket(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var adminId = GetCurrentUserId();
                if (adminId == Guid.Empty) return Unauthorized();
                var ticket = await _context.SupportTickets.FirstOrDefaultAsync(t => t.Id == id);
                if (ticket == null) return NotFound(new { success = false, message = "التذكرة غير موجودة" });

                ticket.AssignedToAdminId = adminId;
                ticket.Status = ticket.Status == SupportTicketStatus.Open ? SupportTicketStatus.InProgress : ticket.Status;
                ticket.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();
                await LogSupportAction("claim", "ticket", id.ToString(), $"status={ticket.Status};assignedTo={adminId}");
                await _hub.Clients.Group($"ticket:{id}").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString(), assignedToAdminId = adminId });
                _metrics.EventPublished("ticket.updated");
                await _hub.Clients.Group($"user:{ticket.RetailerId}").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString() });
                _metrics.EventPublished("ticket.updated");
                return Ok(new { success = true, message = "تم استلام التذكرة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── PATCH /api/admin/support/tickets/{id}/status ────────────────────────
        [HttpPatch("support/tickets/{id:guid}/status")]
        public async Task<IActionResult> UpdateSupportTicketStatus(Guid id, [FromBody] UpdateSupportTicketStatusDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (!Enum.TryParse<SupportTicketStatus>(request.Status, true, out var status))
                    return BadRequest(new { success = false, message = "حالة التذكرة غير صالحة" });

                var ticket = await _context.SupportTickets.FirstOrDefaultAsync(t => t.Id == id);
                if (ticket == null) return NotFound(new { success = false, message = "التذكرة غير موجودة" });
                var oldStatus = ticket.Status;
                ticket.Status = status;
                ticket.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();
                await LogSupportAction("status-change", "ticket", id.ToString(), $"from={oldStatus};to={ticket.Status}");
                await _hub.Clients.Group($"ticket:{id}").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString() });
                _metrics.EventPublished("ticket.updated");
                await _hub.Clients.Group($"user:{ticket.RetailerId}").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString() });
                _metrics.EventPublished("ticket.updated");
                return Ok(new { success = true, message = "تم تحديث الحالة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        // ── POST /api/admin/support/tickets/{id}/messages ───────────────────────
        [HttpPost("support/tickets/{id:guid}/messages")]
        [EnableRateLimiting("admin-support-message-send")]
        public async Task<IActionResult> AddSupportTicketMessage(Guid id, [FromBody] AddSupportTicketMessageDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var adminId = GetCurrentUserId();
                if (adminId == Guid.Empty) return Unauthorized();
                if (string.IsNullOrWhiteSpace(request.Message))
                    return BadRequest(new { success = false, message = "الرسالة مطلوبة" });
                var idemKey = Request.Headers["Idempotency-Key"].ToString();
                if (!string.IsNullOrWhiteSpace(idemKey))
                {
                    var scope = $"admin-support-msg:{adminId}:{id}:{idemKey.Trim()}";
                    if (_idempotency.IsDuplicate(scope, TimeSpan.FromSeconds(30)))
                        return Ok(new { success = true, message = "تم تجاهل إعادة الإرسال المكررة" });
                }

                var ticket = await _context.SupportTickets.FirstOrDefaultAsync(t => t.Id == id);
                if (ticket == null) return NotFound(new { success = false, message = "التذكرة غير موجودة" });
                ticket.AssignedToAdminId = ticket.AssignedToAdminId ?? adminId;
                if (!request.IsInternalNote)
                    ticket.Status = SupportTicketStatus.WaitingCustomer;
                ticket.UpdatedAt = DateTime.UtcNow;

                _context.SupportTicketMessages.Add(new SupportTicketMessage
                {
                    TicketId = id,
                    SenderUserId = adminId,
                    IsFromSupportAgent = true,
                    IsInternalNote = request.IsInternalNote,
                    Message = request.Message.Trim()
                });

                await _context.SaveChangesAsync();
                await LogSupportAction(
                    request.IsInternalNote ? "internal-note" : "reply",
                    "ticket",
                    id.ToString(),
                    request.IsInternalNote ? "internal=true" : $"status={ticket.Status}");
                await _hub.Clients.Group($"ticket:{id}").SendAsync("ticket.message.created", new { ticketId = id, from = request.IsInternalNote ? "support-internal" : "support" });
                _metrics.EventPublished("ticket.message.created");
                if (!request.IsInternalNote)
                {
                    await _hub.Clients.Group($"user:{ticket.RetailerId}").SendAsync("ticket.updated", new { ticketId = id, status = ticket.Status.ToString() });
                    _metrics.EventPublished("ticket.updated");
                }
                return Ok(new { success = true, message = "تم إرسال الرسالة" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("support/macros")]
        public async Task<IActionResult> GetSupportMacros([FromQuery] bool activeOnly = true)
        {
            var query = _context.SupportMacros.AsQueryable();
            if (activeOnly) query = query.Where(m => m.IsActive);
            var data = await query
                .OrderBy(m => m.SortOrder)
                .ThenBy(m => m.CreatedAt)
                .Select(m => new { m.Id, m.Title, m.Body, m.Category, m.IsActive, m.SortOrder, m.UpdatedAt })
                .ToListAsync();
            return Ok(new { success = true, data });
        }

        [HttpPost("support/macros")]
        public async Task<IActionResult> CreateSupportMacro([FromBody] UpsertSupportMacroDto request)
        {
            if (string.IsNullOrWhiteSpace(request.Title) || string.IsNullOrWhiteSpace(request.Body))
                return BadRequest(new { success = false, message = "عنوان الماكرو ونصه مطلوبان" });
            var macro = new SupportMacro
            {
                Title = request.Title.Trim(),
                Body = request.Body.Trim(),
                Category = string.IsNullOrWhiteSpace(request.Category) ? "General" : request.Category.Trim(),
                IsActive = request.IsActive ?? true,
                SortOrder = request.SortOrder ?? 0
            };
            _context.SupportMacros.Add(macro);
            await _context.SaveChangesAsync();
            await LogSupportAction("macro-create", "macro", macro.Id.ToString(), $"title={macro.Title};active={macro.IsActive}");
            return Ok(new { success = true, data = new { macro.Id }, message = "تم إنشاء الماكرو" });
        }

        [HttpPatch("support/macros/{id:guid}")]
        public async Task<IActionResult> UpdateSupportMacro(Guid id, [FromBody] UpsertSupportMacroDto request)
        {
            var macro = await _context.SupportMacros.FirstOrDefaultAsync(m => m.Id == id);
            if (macro == null) return NotFound(new { success = false, message = "الماكرو غير موجود" });
            if (!string.IsNullOrWhiteSpace(request.Title)) macro.Title = request.Title.Trim();
            if (!string.IsNullOrWhiteSpace(request.Body)) macro.Body = request.Body.Trim();
            if (!string.IsNullOrWhiteSpace(request.Category)) macro.Category = request.Category.Trim();
            if (request.IsActive.HasValue) macro.IsActive = request.IsActive.Value;
            if (request.SortOrder.HasValue) macro.SortOrder = request.SortOrder.Value;
            macro.UpdatedAt = DateTime.UtcNow;
            await _context.SaveChangesAsync();
            await LogSupportAction("macro-update", "macro", macro.Id.ToString(), $"title={macro.Title};active={macro.IsActive};sort={macro.SortOrder}");
            return Ok(new { success = true, message = "تم تحديث الماكرو" });
        }

        [HttpGet("realtime/metrics")]
        public IActionResult GetRealtimeMetrics() => Ok(new { success = true, data = _metrics.Snapshot() });

        // ── helpers ──────────────────────────────────────────────────────────────
        private Guid GetCurrentUserId()
        {
            var val = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            return Guid.TryParse(val, out var id) ? id : Guid.Empty;
        }

        private async Task LogSupportAction(string action, string entityType, string entityId, string? metadata = null)
        {
            var actorId = GetCurrentUserId();
            var actorIdText = actorId == Guid.Empty ? null : actorId.ToString();
            var actorName = User.FindFirstValue("name") ?? User.FindFirstValue(ClaimTypes.Name);
            _context.SupportActionLogs.Add(new SupportActionLog
            {
                Action = action,
                EntityType = entityType,
                EntityId = entityId,
                Metadata = metadata,
                ActorUserId = actorIdText,
                ActorName = actorName
            });
            await _context.SaveChangesAsync();
        }

        private static (DateTime start, DateTime prevStart) PeriodBounds(DateTime now, string period)
        {
            var days = period switch { "7d" => 7, "30d" => 30, "90d" => 90, "1y" => 365, _ => 30 };
            var start = now.AddDays(-days);
            return (start, start.AddDays(-days));
        }

        private static string Slugify(string input)
        {
            var raw = (input ?? string.Empty).Trim().ToLowerInvariant();
            raw = Regex.Replace(raw, @"[^a-z0-9]+", "-");
            raw = Regex.Replace(raw, @"-+", "-").Trim('-');
            if (raw.Length < 3) raw = $"merchant-{Guid.NewGuid().ToString("N")[..6]}";
            return raw.Length > 50 ? raw[..50].Trim('-') : raw;
        }

        private async Task<string> GenerateUniqueCatalogSlugAsync(string storeName)
        {
            var baseSlug = Slugify(storeName);
            if (ReservedCatalogSlugs.Contains(baseSlug)) baseSlug = $"shop-{baseSlug}";
            var slug = baseSlug;
            var n = 2;
            while (await _context.Merchants.AnyAsync(m => m.CatalogSlug.ToLower() == slug))
            {
                var suffix = $"-{n++}";
                var trimmed = baseSlug.Length + suffix.Length > 50 ? baseSlug[..(50 - suffix.Length)] : baseSlug;
                slug = $"{trimmed}{suffix}";
            }
            return slug;
        }
    }

    // ── DTOs ───────────────────────────────────────────────────────────────────
    public class InviteTeamDto       { public string FullName { get; set; } = ""; public string PhoneNumber { get; set; } = ""; public string? Email { get; set; } public string? DisplayRole { get; set; } }
    public class UpdateTeamRoleDto   { public string DisplayRole { get; set; } = ""; }
    public class CreateMerchantDto   { public string FullName { get; set; } = ""; public string StoreName { get; set; } = ""; public string PhoneNumber { get; set; } = ""; public string? City { get; set; } }
    public class VerifyMerchantDto   { public string Status { get; set; } = ""; public string? Note { get; set; } }
    public class CreditLimitDto      { public decimal NewLimitIQD { get; set; } public string? Reason { get; set; } }
    public class ResolveDisputeDto   { public string Resolution { get; set; } = ""; public string Action { get; set; } = "Resolve"; public decimal? RefundAmountIQD { get; set; } }
    public class SetExchangeRateDto  { public decimal UsdToIQD { get; set; } }
    public class ForceStatusDto      { public string Status { get; set; } = ""; public string? Reason { get; set; } }
    public class ApproveProductDto   { public bool Approved { get; set; } public string? Reason { get; set; } }
    public class UpdateSupportTicketStatusDto { public string Status { get; set; } = ""; }
    public class AddSupportTicketMessageDto { public string Message { get; set; } = ""; public bool IsInternalNote { get; set; } = false; }
    public class UpsertSupportMacroDto
    {
        public string? Title { get; set; }
        public string? Body { get; set; }
        public string? Category { get; set; }
        public bool? IsActive { get; set; }
        public int? SortOrder { get; set; }
    }
    public class PlatformSettingsPatchDto
    {
        public decimal? CommissionRate { get; set; }
        public decimal? MinOrderIQD { get; set; }
        public bool? MaintenanceMode { get; set; }
    }
}
