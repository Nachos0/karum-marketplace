using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Security.Claims;
using System.Collections.Generic;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;
using ClosedXML.Excel;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/merchants/me")]
    [Authorize]
    public class MerchantMeController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly INotificationDeliveryService _notificationService;
        private const decimal CommissionRate = 0.02m;

        public MerchantMeController(KarumDbContext context, INotificationDeliveryService notificationService)
        {
            _context = context;
            _notificationService = notificationService;
        }

        [HttpGet("orders")]
        public async Task<IActionResult> GetOrders(
            [FromQuery] string? status = null,
            [FromQuery] int page = 1,
            [FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var query = _context.Orders.Where(o => o.MerchantId == merchantId);

                if (!string.IsNullOrEmpty(status) && Enum.TryParse<OrderStatus>(status, true, out var parsedStatus))
                    query = query.Where(o => o.Status == parsedStatus);

                var total = await query.CountAsync();

                var orders = await query
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems)
                    .OrderByDescending(o => o.OrderDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .Select(o => new
                    {
                        o.Id, o.OrderNumber, o.OrderDate, o.TotalAmountIQD, o.FinalTotalIQD,
                        Status = o.Status.ToString(), o.StatusUpdatedAt,
                        PaymentMethod = o.PaymentMethod.ToString(),
                        RetailerName = o.Retailer != null ? o.Retailer.StoreName : "",
                        RetailerPhone = o.Retailer != null ? o.Retailer.PhoneNumber : "",
                        RetailerFullName = o.Retailer != null ? o.Retailer.FullName : "",
                        RetailerNeighborhood = o.Retailer != null && o.Retailer.NeighborhoodZoneId.HasValue ? o.Retailer.NeighborhoodZoneId.Value.ToString() : "",
                        RetailerReputationScore = o.Retailer != null ? o.Retailer.ReputationScore : 0,
                        o.DeliveryAddress, o.Notes, o.DeliveryZoneId, o.ScheduledDeliveryDate,
                        PaymentStatus = o.PaymentStatus.ToString(),
                        ItemCount = o.OrderItems.Count,
                        Items = o.OrderItems.Select(oi => new
                        {
                            oi.Id, oi.ProductId, oi.ProductName,
                            Unit = oi.Unit.ToString(),
                            oi.Quantity, oi.FulfilledQuantity, oi.UnitPriceIQD, oi.SubtotalIQD
                        })
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = orders, pagination = new { page, pageSize, total } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPatch("orders/{id}/status")]
        public async Task<IActionResult> UpdateOrderStatus(Guid id, [FromBody] OrderStatusUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var order = await _context.Orders
                    .Include(o => o.OrderItems).ThenInclude(oi => oi.Product)
                    .FirstOrDefaultAsync(o => o.Id == id && o.MerchantId == merchantId);

                if (order == null) return NotFound(new { success = false, message = "الطلب غير موجود" });

                if (!Enum.TryParse<OrderStatus>(request.Status, true, out var newStatus))
                    return BadRequest(new { success = false, message = "الحالة غير صحيحة" });

                var validTransitions = new Dictionary<OrderStatus, OrderStatus[]>
                {
                    [OrderStatus.Pending] = new[] { OrderStatus.Accepted, OrderStatus.Cancelled },
                    [OrderStatus.Accepted] = new[] { OrderStatus.Preparing, OrderStatus.Cancelled },
                    [OrderStatus.Preparing] = new[] { OrderStatus.OutForDelivery },
                    [OrderStatus.OutForDelivery] = new[] { OrderStatus.Delivered },
                    [OrderStatus.Delivered] = Array.Empty<OrderStatus>(),
                    [OrderStatus.Cancelled] = Array.Empty<OrderStatus>()
                };

                if (validTransitions.TryGetValue(order.Status, out var allowed) && !allowed.Contains(newStatus))
                    return BadRequest(new { success = false, message = $"لا يمكن الانتقال من {order.Status} إلى {newStatus}" });

                order.Status = newStatus;
                order.StatusUpdatedAt = DateTime.UtcNow;

                if (newStatus == OrderStatus.Delivered)
                {
                    order.ActualDeliveryDate = DateTime.UtcNow;
                    order.PaymentStatus = PaymentStatus.Paid;

                    var retailer = await _context.Retailers.FindAsync(order.RetailerId);
                    if (retailer != null) retailer.TotalOrdersCompleted++;

                    var completedCount = await _context.Orders
                        .CountAsync(o => o.RetailerId == order.RetailerId && o.Status == OrderStatus.Delivered);
                    if (completedCount == 3)
                    {
                        var reward = await _context.ReferralRewards
                            .FirstOrDefaultAsync(r => r.ReferredId == order.RetailerId && r.Status == RewardStatus.Pending);
                        if (reward != null)
                        {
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
                        }
                    }
                }

                if (newStatus == OrderStatus.Cancelled && !string.IsNullOrEmpty(request.Note))
                {
                    order.CancellationReason = request.Note;
                    foreach (var item in order.OrderItems)
                        if (item.Product != null) item.Product.StockQuantity += item.Quantity;
                }

                var statusLabel = newStatus switch
                {
                    OrderStatus.Accepted => "تم قبول طلبك",
                    OrderStatus.Preparing => "طلبك قيد التجهيز",
                    OrderStatus.OutForDelivery => "طلبك في الطريق إليك",
                    OrderStatus.Delivered => "تم توصيل طلبك",
                    OrderStatus.Cancelled => "تم إلغاء طلبك",
                    _ => "تم تحديث حالة طلبك"
                };

                _context.Notifications.Add(new Notification
                {
                    UserId = order.RetailerId,
                    Title = "تحديث الطلب",
                    Body = statusLabel,
                    Type = NotificationType.StatusUpdate,
                    RelatedEntityId = order.Id.ToString(),
                    RelatedEntityType = "Order"
                });

                await _context.SaveChangesAsync();

                _ = _notificationService.SendNotificationAsync(order.RetailerId, "تحديث الطلب",
                    statusLabel, NotificationType.StatusUpdate, order.Id.ToString());

                return Ok(new { success = true, data = new { orderId = id, status = newStatus.ToString() } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("products")]
        public async Task<IActionResult> GetProducts([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var total = await _context.Products.CountAsync(p => p.MerchantId == merchantId);
                var products = await _context.Products
                    .Include(p => p.PriceTiers)
                    .Where(p => p.MerchantId == merchantId)
                    .OrderByDescending(p => p.CreatedAt)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .Select(p => new
                    {
                        p.Id, p.NameAr, p.NameEn, p.Category, p.SubCategory,
                        p.BasePriceIQD, p.BasePriceUSD, p.ImageUrl,
                        Unit = p.Unit.ToString(), p.StockQuantity, p.MinOrderQuantity,
                        p.ReorderPoint, p.IsActive, p.IsFeatured, p.CreatedAt,
                        PriceTiers = p.PriceTiers.Select(t => new { t.Id, t.MinQuantity, t.PriceIQD })
                    })
                    .ToListAsync();

                return Ok(new { success = true, data = products, pagination = new { page, pageSize, total } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("products")]
        public async Task<IActionResult> CreateProduct([FromBody] ProductCreateFullDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                if (!Enum.TryParse<ProductUnit>(request.Unit, true, out var unit))
                    unit = ProductUnit.Piece;

                var product = new Product
                {
                    MerchantId = merchantId,
                    NameAr = request.NameAr,
                    NameEn = request.NameEn ?? "",
                    Description = request.Description ?? "",
                    Category = request.Category ?? "عام",
                    SubCategory = request.SubCategory ?? "",
                    BasePriceIQD = request.BasePriceIQD,
                    BasePriceUSD = request.BasePriceUSD,
                    ImageUrl = request.ImageUrl ?? "",
                    Unit = unit,
                    StockQuantity = request.StockQuantity,
                    MinOrderQuantity = request.MinOrderQuantity > 0 ? request.MinOrderQuantity : 1,
                    ReorderPoint = request.ReorderPoint,
                    IsActive = true
                };

                _context.Products.Add(product);

                if (request.PriceTiers != null)
                {
                    foreach (var tier in request.PriceTiers)
                    {
                        _context.ProductPriceTiers.Add(new ProductPriceTier
                        {
                            ProductId = product.Id,
                            MinQuantity = tier.MinQuantity,
                            PriceIQD = tier.PriceIQD
                        });
                    }
                }

                await _context.SaveChangesAsync();
                return Ok(new { success = true, data = new { product.Id }, message = "تم إضافة المنتج" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPut("products/{id}")]
        public async Task<IActionResult> UpdateProduct(Guid id, [FromBody] ProductCreateFullDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products
                    .Include(p => p.PriceTiers)
                    .FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (product == null) return NotFound(new { success = false, message = "المنتج غير موجود" });

                if (!string.IsNullOrEmpty(request.NameAr)) product.NameAr = request.NameAr;
                if (request.NameEn != null) product.NameEn = request.NameEn;
                if (request.Description != null) product.Description = request.Description;
                if (request.Category != null) product.Category = request.Category;
                if (request.SubCategory != null) product.SubCategory = request.SubCategory;
                if (request.BasePriceIQD > 0) product.BasePriceIQD = request.BasePriceIQD;
                if (request.BasePriceUSD > 0) product.BasePriceUSD = request.BasePriceUSD;
                if (!string.IsNullOrEmpty(request.ImageUrl)) product.ImageUrl = request.ImageUrl;
                if (request.StockQuantity >= 0) product.StockQuantity = request.StockQuantity;
                if (request.MinOrderQuantity > 0) product.MinOrderQuantity = request.MinOrderQuantity;
                if (request.ReorderPoint >= 0) product.ReorderPoint = request.ReorderPoint;
                if (!string.IsNullOrEmpty(request.Unit) && Enum.TryParse<ProductUnit>(request.Unit, true, out var unit))
                    product.Unit = unit;

                if (request.PriceTiers != null)
                {
                    _context.ProductPriceTiers.RemoveRange(product.PriceTiers);
                    foreach (var tier in request.PriceTiers)
                    {
                        _context.ProductPriceTiers.Add(new ProductPriceTier
                        {
                            ProductId = product.Id,
                            MinQuantity = tier.MinQuantity,
                            PriceIQD = tier.PriceIQD
                        });
                    }
                }

                product.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم التحديث" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("products/{id}")]
        public async Task<IActionResult> GetProduct(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products
                    .Include(p => p.PriceTiers)
                    .FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (product == null) return NotFound(new { success = false, message = "المنتج غير موجود" });

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        product.Id, product.NameAr, product.NameEn, product.Category, product.SubCategory,
                        product.BasePriceIQD, product.BasePriceUSD, product.ImageUrl,
                        Unit = product.Unit.ToString(), product.StockQuantity, product.MinOrderQuantity,
                        product.ReorderPoint, product.IsActive, product.IsFeatured, product.CreatedAt,
                        PriceTiers = product.PriceTiers.Select(t => new { t.Id, t.MinQuantity, t.PriceIQD })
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

        [HttpPatch("products/{id}")]
        public async Task<IActionResult> PatchProduct(Guid id, [FromBody] ProductPatchDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products.FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (product == null) return NotFound(new { success = false, message = "المنتج غير موجود" });

                if (request.IsActive.HasValue) product.IsActive = request.IsActive.Value;
                if (request.IsFeatured.HasValue) product.IsFeatured = request.IsFeatured.Value;
                if (request.BasePriceIQD.HasValue && request.BasePriceIQD.Value > 0) product.BasePriceIQD = request.BasePriceIQD.Value;
                if (request.StockQuantity.HasValue && request.StockQuantity.Value >= 0) product.StockQuantity = request.StockQuantity.Value;

                product.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم التحديث" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpDelete("products/{id}")]
        public async Task<IActionResult> DeleteProduct(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products.FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (product == null) return NotFound();

                product.IsActive = false;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم حذف المنتج" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("products/bulk-upload")]
        public async Task<IActionResult> BulkUpload(IFormFile file)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                if (file == null || !file.FileName.EndsWith(".xlsx"))
                    return BadRequest(new { success = false, message = "يرجى رفع ملف Excel بصيغة .xlsx" });

                var created = 0;
                var errors = new List<string>();

                using var stream = new MemoryStream();
                await file.CopyToAsync(stream);
                using var workbook = new XLWorkbook(stream);
                var ws = workbook.Worksheets.First();

                foreach (var row in ws.RowsUsed().Skip(1))
                {
                    try
                    {
                        var nameAr = row.Cell(1).GetString();
                        if (string.IsNullOrWhiteSpace(nameAr)) continue;

                        var unitStr = row.Cell(2).GetString();
                        if (!Enum.TryParse<ProductUnit>(unitStr, true, out var unit)) unit = ProductUnit.Piece;

                        row.Cell(3).TryGetValue<decimal>(out var priceIQD);
                        var category = row.Cell(4).GetString();
                        row.Cell(5).TryGetValue<int>(out var stock);
                        row.Cell(6).TryGetValue<int>(out var minQty);
                        if (minQty < 1) minQty = 1;

                        _context.Products.Add(new Product
                        {
                            MerchantId = merchantId,
                            NameAr = nameAr,
                            BasePriceIQD = priceIQD,
                            Category = string.IsNullOrWhiteSpace(category) ? "عام" : category,
                            Unit = unit,
                            StockQuantity = stock,
                            MinOrderQuantity = minQty
                        });
                        created++;
                    }
                    catch (Exception rowEx)
                    {
                        errors.Add($"صف {row.RowNumber()}: {rowEx.Message}");
                    }
                }

                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { created, errors } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPatch("products/{id}/stock")]
        public async Task<IActionResult> UpdateStock(Guid id, [FromBody] StockUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products.FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (product == null) return NotFound();

                product.StockQuantity = Math.Max(0, request.NewQuantity);
                product.IsActive = product.StockQuantity > 0;
                product.UpdatedAt = DateTime.UtcNow;

                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { product.Id, product.StockQuantity, product.IsActive } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("analytics")]
        public async Task<IActionResult> GetAnalytics([FromQuery] string period = "30d")
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var days = period switch { "7d" => 7, "90d" => 90, _ => 30 };
                var from = DateTime.UtcNow.AddDays(-days);

                var orders = await _context.Orders
                    .Include(o => o.OrderItems)
                    .Where(o => o.MerchantId == merchantId && o.OrderDate >= from)
                    .ToListAsync();

                var deliveredOrders = orders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var totalRevenue = deliveredOrders.Sum(o => o.FinalTotalIQD);
                var commission = totalRevenue * CommissionRate;

                var topProducts = orders
                    .SelectMany(o => o.OrderItems)
                    .GroupBy(oi => new { oi.ProductId, oi.ProductName })
                    .Select(g => new
                    {
                        productId = g.Key.ProductId,
                        productName = g.Key.ProductName,
                        totalQuantity = g.Sum(oi => oi.Quantity),
                        totalRevenueIQD = g.Sum(oi => oi.SubtotalIQD)
                    })
                    .OrderByDescending(p => p.totalRevenueIQD)
                    .Take(5)
                    .ToList();

                var revenueByDay = deliveredOrders
                    .GroupBy(o => o.OrderDate.Date)
                    .Select(g => new { date = g.Key, revenueIQD = g.Sum(o => o.FinalTotalIQD) })
                    .OrderBy(g => g.date)
                    .ToList();

                var totalRetailers = orders.Select(o => o.RetailerId).Distinct().Count();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        period,
                        totalOrders = orders.Count,
                        deliveredOrders = deliveredOrders.Count,
                        totalRevenueIQD = totalRevenue,
                        commissionIQD = commission,
                        netProfitIQD = totalRevenue - commission,
                        uniqueRetailers = totalRetailers,
                        topProducts,
                        revenueByDay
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

        [HttpGet("inventory-alerts")]
        public async Task<IActionResult> GetInventoryAlerts()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var products = await _context.Products
                    .Where(p => p.MerchantId == merchantId && p.IsActive && p.StockQuantity <= p.ReorderPoint)
                    .Select(p => new
                    {
                        p.Id, p.NameAr, p.StockQuantity, p.ReorderPoint, p.AverageDailySales,
                        daysRemaining = p.AverageDailySales > 0 ? (int)(p.StockQuantity / p.AverageDailySales) : 0
                    })
                    .OrderBy(p => p.StockQuantity)
                    .ToListAsync();

                return Ok(new { success = true, data = products });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("finances")]
        public async Task<IActionResult> GetFinances(
            [FromQuery] int? month = null,
            [FromQuery] int? year = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var now = DateTime.UtcNow;
                var m = month ?? now.Month;
                var y = year ?? now.Year;
                var from = new DateTime(y, m, 1, 0, 0, 0, DateTimeKind.Utc);
                var to = from.AddMonths(1);

                var orders = await _context.Orders
                    .Include(o => o.OrderItems)
                    .Where(o => o.MerchantId == merchantId && o.OrderDate >= from && o.OrderDate < to)
                    .ToListAsync();

                var delivered = orders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var totalRevenue = delivered.Sum(o => o.FinalTotalIQD);
                var commission = totalRevenue * CommissionRate;

                var pendingCreditCollections = await _context.Orders
                    .Where(o => o.MerchantId == merchantId && o.PaymentMethod == PaymentMethod.Credit
                        && o.PaymentStatus == PaymentStatus.Pending)
                    .SumAsync(o => (decimal?)o.FinalTotalIQD) ?? 0m;

                var revenueByDay = delivered
                    .GroupBy(o => o.OrderDate.Day)
                    .Select(g => new { day = g.Key, revenueIQD = g.Sum(o => o.FinalTotalIQD) })
                    .OrderBy(g => g.day)
                    .ToList();

                var topProducts = orders
                    .SelectMany(o => o.OrderItems)
                    .GroupBy(oi => new { oi.ProductId, oi.ProductName })
                    .Select(g => new
                    {
                        productId = g.Key.ProductId,
                        productName = g.Key.ProductName,
                        totalRevenueIQD = g.Sum(oi => oi.SubtotalIQD)
                    })
                    .OrderByDescending(p => p.totalRevenueIQD)
                    .Take(5)
                    .ToList();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        month = m, year = y,
                        totalOrders = orders.Count,
                        totalRevenueIQD = totalRevenue,
                        platformCommissionIQD = commission,
                        netProfitIQD = totalRevenue - commission,
                        pendingCreditCollections,
                        revenueByDay,
                        topProducts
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

        [HttpGet("customers")]
        public async Task<IActionResult> GetCustomers([FromQuery] int page = 1, [FromQuery] int pageSize = 50)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var rawGroups = await _context.Orders
                    .Where(o => o.MerchantId == merchantId)
                    .Include(o => o.Retailer)
                    .GroupBy(o => o.RetailerId)
                    .Select(g => new
                    {
                        retailerId = g.Key,
                        retailer = g.First().Retailer,
                        totalSpentIQD = g.Sum(o => o.FinalTotalIQD),
                        orderCount = g.Count(),
                        lastOrderDate = g.Max(o => o.OrderDate)
                    })
                    .OrderByDescending(c => c.totalSpentIQD)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .ToListAsync();

                var retailerIds = rawGroups.Select(g => g.retailerId).ToList();
                var credits = await _context.RetailerCredits
                    .Where(c => retailerIds.Contains(c.RetailerId))
                    .ToListAsync();
                var creditMap = credits.ToDictionary(c => c.RetailerId);

                var customerData = rawGroups.Select(g =>
                {
                    creditMap.TryGetValue(g.retailerId, out var credit);
                    return new
                    {
                        retailerId = g.retailerId,
                        retailerName = g.retailer?.StoreName ?? "",
                        phoneNumber = g.retailer?.PhoneNumber ?? "",
                        neighborhoodZoneId = g.retailer?.NeighborhoodZoneId,
                        reputationScore = g.retailer?.ReputationScore ?? 0,
                        totalSpentIQD = g.totalSpentIQD,
                        orderCount = g.orderCount,
                        lastOrderDate = g.lastOrderDate,
                        creditLimitIQD = credit?.CreditLimitIQD ?? 0m,
                        usedCreditIQD = credit?.UsedCreditIQD ?? 0m,
                        creditStatus = credit == null ? "none"
                            : credit.UsedCreditIQD == 0 ? "clear"
                            : credit.UsedCreditIQD >= credit.CreditLimitIQD ? "maxed"
                            : "active"
                    };
                }).ToList();

                var total = await _context.Orders
                    .Where(o => o.MerchantId == merchantId)
                    .Select(o => o.RetailerId)
                    .Distinct()
                    .CountAsync();

                return Ok(new { success = true, data = customerData, pagination = new { page, pageSize, total } });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("promotions")]
        public async Task<IActionResult> CreatePromotion([FromBody] PromotionCreateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var product = await _context.Products.FirstOrDefaultAsync(p => p.Id == request.ProductId && p.MerchantId == merchantId);
                if (product == null) return NotFound(new { success = false, message = "المنتج غير موجود" });

                if (!Enum.TryParse<DiscountType>(request.DiscountType, true, out var discountType))
                    return BadRequest(new { success = false, message = "نوع الخصم غير صحيح" });

                var promo = new Promotion
                {
                    MerchantId = merchantId,
                    ProductId = request.ProductId,
                    DiscountType = discountType,
                    DiscountValue = request.DiscountValue,
                    StartsAt = request.StartsAt,
                    EndsAt = request.EndsAt,
                    MaxRedemptions = request.MaxRedemptions,
                    IsActive = true
                };

                _context.Promotions.Add(promo);
                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { promo.Id }, message = "تم إنشاء العرض" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("promotions")]
        public async Task<IActionResult> GetPromotions()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var promos = await _context.Promotions
                    .Include(p => p.Product)
                    .Where(p => p.MerchantId == merchantId)
                    .OrderByDescending(p => p.CreatedAt)
                    .Select(p => new
                    {
                        p.Id, p.ProductId,
                        productName = p.Product != null ? p.Product.NameAr : "",
                        DiscountType = p.DiscountType.ToString(),
                        p.DiscountValue, p.StartsAt, p.EndsAt,
                        p.MaxRedemptions, p.RedeemedCount, p.IsActive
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

        [HttpPatch("promotions/{id}")]
        public async Task<IActionResult> UpdatePromotion(int id, [FromBody] PromotionUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var promo = await _context.Promotions.FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (promo == null) return NotFound();

                if (request.StartsAt.HasValue) promo.StartsAt = request.StartsAt.Value;
                if (request.EndsAt.HasValue) promo.EndsAt = request.EndsAt.Value;
                if (request.IsActive.HasValue) promo.IsActive = request.IsActive.Value;
                if (request.MaxRedemptions.HasValue) promo.MaxRedemptions = request.MaxRedemptions.Value;

                await _context.SaveChangesAsync();
                return Ok(new { success = true, message = "تم التحديث" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpDelete("promotions/{id}")]
        public async Task<IActionResult> DeletePromotion(int id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var promo = await _context.Promotions.FirstOrDefaultAsync(p => p.Id == id && p.MerchantId == merchantId);
                if (promo == null) return NotFound();

                promo.IsActive = false;
                await _context.SaveChangesAsync();
                return Ok(new { success = true });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("profile")]
        public async Task<IActionResult> GetProfile()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        merchant.Id, merchant.StoreName, merchant.Email, merchant.FullName,
                        merchant.PhoneNumber, merchant.WhatsAppNumber, merchant.LogoUrl,
                        merchant.BannerUrl, merchant.City, merchant.MinimumOrderValueIQD,
                        merchant.DeliveryZones,
                        VerificationStatus = merchant.VerificationStatus.ToString(),
                        merchant.VerifiedAt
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

        [HttpPost("verification")]
        public async Task<IActionResult> SubmitVerification([FromBody] VerificationSubmitDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                if (!string.IsNullOrEmpty(request.LicenseDocumentUrl))
                    merchant.VerificationDocUrl = request.LicenseDocumentUrl;

                merchant.VerificationStatus = VerificationStatus.Pending;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم إرسال طلب التحقق بنجاح" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPatch("profile")]
        public async Task<IActionResult> UpdateProfile([FromBody] MerchantProfileUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                if (!string.IsNullOrEmpty(request.StoreName)) merchant.StoreName = request.StoreName;
                if (!string.IsNullOrEmpty(request.LogoUrl)) merchant.LogoUrl = request.LogoUrl;
                if (!string.IsNullOrEmpty(request.BannerUrl)) merchant.BannerUrl = request.BannerUrl;
                if (!string.IsNullOrEmpty(request.PhoneNumber)) merchant.PhoneNumber = request.PhoneNumber;
                if (!string.IsNullOrEmpty(request.WhatsAppNumber)) merchant.WhatsAppNumber = request.WhatsAppNumber;
                if (request.DeliveryZones != null) merchant.DeliveryZones = request.DeliveryZones;

                merchant.UpdatedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();

                return Ok(new { success = true, message = "تم تحديث الملف الشخصي" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("overview")]
        public async Task<IActionResult> GetOverview([FromQuery] string period = "30d")
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var days = period switch { "7d" => 7, "90d" => 90, "1y" => 365, _ => 30 };
                var now = DateTime.UtcNow;
                var from = now.AddDays(-days);
                var prevFrom = from.AddDays(-days);

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                var currentOrders = await _context.Orders
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems)
                    .Where(o => o.MerchantId == merchantId && o.OrderDate >= from)
                    .ToListAsync();

                var prevOrders = await _context.Orders
                    .Where(o => o.MerchantId == merchantId && o.OrderDate >= prevFrom && o.OrderDate < from)
                    .ToListAsync();

                var currentDelivered = currentOrders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var prevDelivered = prevOrders.Where(o => o.Status == OrderStatus.Delivered).ToList();

                var totalSales = currentDelivered.Sum(o => o.FinalTotalIQD);
                var prevSales = prevDelivered.Sum(o => o.FinalTotalIQD);
                var totalOrders = currentOrders.Count;
                var prevOrdersCount = prevOrders.Count;
                var avgOrderValue = totalOrders > 0 ? currentOrders.Average(o => o.FinalTotalIQD) : 0m;
                var prevAvg = prevOrdersCount > 0 ? prevOrders.Average(o => o.FinalTotalIQD) : 0m;
                var activeCustomers = currentOrders.Select(o => o.RetailerId).Distinct().Count();
                var prevCustomers = prevOrders.Select(o => o.RetailerId).Distinct().Count();

                static double Trend(decimal cur, decimal prev) =>
                    prev == 0 ? 0 : Math.Round((double)((cur - prev) / prev * 100), 1);

                var salesByDay = currentDelivered
                    .GroupBy(o => o.OrderDate.Date)
                    .Select(g => new { date = g.Key.ToString("yyyy-MM-dd"), currentIQD = g.Sum(o => o.FinalTotalIQD) })
                    .OrderBy(g => g.date)
                    .ToList();

                var prevSalesByDay = prevDelivered
                    .GroupBy(o => o.OrderDate.Date)
                    .ToDictionary(g => g.Key.AddDays(days).ToString("yyyy-MM-dd"), g => g.Sum(o => o.FinalTotalIQD));

                var salesByDayMerged = salesByDay.Select(d => new
                {
                    d.date,
                    d.currentIQD,
                    previousIQD = prevSalesByDay.TryGetValue(d.date, out var p) ? p : 0m
                }).ToList();

                var recentOrders = currentOrders
                    .OrderByDescending(o => o.OrderDate)
                    .Take(5)
                    .Select(o => new
                    {
                        orderNumber = o.OrderNumber,
                        retailerName = o.Retailer?.StoreName ?? "",
                        retailerInitials = o.Retailer?.StoreName?.Length > 0 ? o.Retailer.StoreName.Substring(0, 1) : "",
                        neighborhood = o.Retailer?.NeighborhoodZoneId?.ToString() ?? "",
                        productCount = o.OrderItems.Count,
                        status = o.Status.ToString(),
                        totalIQD = o.FinalTotalIQD
                    }).ToList();

                var pendingOrdersCount = await _context.Orders
                    .CountAsync(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending);

                var oldestPending = await _context.Orders
                    .Where(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending)
                    .OrderBy(o => o.OrderDate)
                    .Select(o => (DateTime?)o.OrderDate)
                    .FirstOrDefaultAsync();

                var oldestPendingMinutes = oldestPending.HasValue
                    ? (int)(now - oldestPending.Value).TotalMinutes : 0;

                var lowStockProducts = await _context.Products
                    .Where(p => p.MerchantId == merchantId && p.IsActive && p.StockQuantity <= p.ReorderPoint)
                    .Select(p => new { p.NameAr, p.StockQuantity })
                    .ToListAsync();

                var unreadNotifications = await _context.Notifications
                    .CountAsync(n => n.UserId == merchantId && !n.IsRead);

                var topProducts = currentOrders
                    .SelectMany(o => o.OrderItems)
                    .GroupBy(oi => new { oi.ProductId, oi.ProductName })
                    .Select(g => new
                    {
                        nameAr = g.Key.ProductName,
                        totalSalesIQD = g.Sum(oi => oi.SubtotalIQD),
                        unitsSold = g.Sum(oi => oi.Quantity)
                    })
                    .OrderByDescending(p => p.totalSalesIQD)
                    .Take(5)
                    .ToList();

                var totalTopSales = topProducts.Sum(p => p.totalSalesIQD);
                var topProductsWithPct = topProducts.Select(p => new
                {
                    p.nameAr,
                    p.totalSalesIQD,
                    p.unitsSold,
                    salesPercentage = totalTopSales > 0 ? Math.Round((double)(p.totalSalesIQD / totalTopSales * 100), 1) : 0.0
                }).ToList();

                var initials = merchant.StoreName.Length > 0 ? merchant.StoreName.Substring(0, 1) : "م";

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        merchantName = merchant.FullName,
                        storeName = merchant.StoreName,
                        avatarInitials = initials,
                        isVerified = merchant.VerificationStatus == VerificationStatus.Verified,
                        kpis = new
                        {
                            totalSalesIQD = totalSales,
                            totalSalesTrend = Trend(totalSales, prevSales),
                            totalOrders,
                            ordersTrend = Trend(totalOrders, prevOrdersCount),
                            avgOrderValueIQD = avgOrderValue,
                            avgOrderTrend = Trend(avgOrderValue, prevAvg),
                            activeCustomers,
                            customersTrend = Trend(activeCustomers, prevCustomers)
                        },
                        salesByDay = salesByDayMerged,
                        recentOrders,
                        todoItems = new
                        {
                            pendingOrdersCount,
                            oldestPendingMinutes,
                            lowStockCount = lowStockProducts.Count,
                            lowStockNames = lowStockProducts.Take(3).Select(p => p.NameAr).ToList(),
                            newReviewsCount = 0,
                            avgRating = 0.0,
                            scheduledPaymentIQD = 0m,
                            scheduledPaymentDate = (DateTime?)null
                        },
                        topProducts = topProductsWithPct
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

        [HttpGet("counts")]
        public async Task<IActionResult> GetCounts()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var pendingOrders = await _context.Orders
                    .CountAsync(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending);

                var lowStockProducts = await _context.Products
                    .CountAsync(p => p.MerchantId == merchantId && p.IsActive && p.StockQuantity <= p.ReorderPoint);

                var unreadNotifications = await _context.Notifications
                    .CountAsync(n => n.UserId == merchantId && !n.IsRead);

                return Ok(new
                {
                    success = true,
                    data = new { pendingOrders, lowStockProducts, unreadNotifications }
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

        private Guid GetCurrentUserId()
        {
            var val = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            return Guid.TryParse(val, out var id) ? id : Guid.Empty;
        }
    }

    // ── DTOs ───────────────────────────────────────────────────────────────────
    public class OrderStatusUpdateDto
    {
        public string Status { get; set; } = string.Empty;
        public string? Note { get; set; }
    }

    public class ProductCreateFullDto
    {
        public string NameAr { get; set; } = string.Empty;
        public string? NameEn { get; set; }
        public string? Description { get; set; }
        public string? Category { get; set; }
        public string? SubCategory { get; set; }
        public decimal BasePriceIQD { get; set; }
        public decimal BasePriceUSD { get; set; }
        public string? ImageUrl { get; set; }
        public string? Unit { get; set; }
        public int StockQuantity { get; set; }
        public int MinOrderQuantity { get; set; } = 1;
        public int ReorderPoint { get; set; }
        public List<PriceTierDto>? PriceTiers { get; set; }
    }

    public class PriceTierDto
    {
        public int MinQuantity { get; set; }
        public decimal PriceIQD { get; set; }
    }

    public class StockUpdateDto
    {
        public int NewQuantity { get; set; }
        public string? Reason { get; set; }
    }

    public class PromotionCreateDto
    {
        public Guid ProductId { get; set; }
        public string DiscountType { get; set; } = string.Empty;
        public decimal DiscountValue { get; set; }
        public DateTime StartsAt { get; set; }
        public DateTime EndsAt { get; set; }
        public int? MaxRedemptions { get; set; }
    }

    public class PromotionUpdateDto
    {
        public DateTime? StartsAt { get; set; }
        public DateTime? EndsAt { get; set; }
        public bool? IsActive { get; set; }
        public int? MaxRedemptions { get; set; }
    }

    public class MerchantProfileUpdateDto
    {
        public string? StoreName { get; set; }
        public string? LogoUrl { get; set; }
        public string? BannerUrl { get; set; }
        public string? PhoneNumber { get; set; }
        public string? WhatsAppNumber { get; set; }
        public List<int>? DeliveryZones { get; set; }
    }

    public class VerificationSubmitDto
    {
        public string? LicenseDocumentUrl { get; set; }
    }

    public class ProductPatchDto
    {
        public bool? IsActive { get; set; }
        public bool? IsFeatured { get; set; }
        public decimal? BasePriceIQD { get; set; }
        public int? StockQuantity { get; set; }
    }
}
