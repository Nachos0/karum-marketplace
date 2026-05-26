using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Security.Claims;
using System.Collections.Generic;
using Karum.Api.Data;
using Karum.Api.Hubs;
using Karum.Api.Models;
using Karum.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using ClosedXML.Excel;
using System.Text.RegularExpressions;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/merchants/me")]
    [Authorize(Roles = "Merchant")]
    public class MerchantMeController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly INotificationDeliveryService _notificationService;
        private readonly IHubContext<RealtimeHub> _hub;
        private readonly RealtimeMetricsService _metrics;
        private const decimal CommissionRate = 0.02m;
        private static readonly Regex CatalogSlugRegex = new("^[a-z0-9]+(?:-[a-z0-9]+)*$", RegexOptions.Compiled);
        private static readonly HashSet<string> ReservedCatalogSlugs = new(StringComparer.OrdinalIgnoreCase)
        {
            "api", "admin", "catalog", "order", "orders", "m", "merchant", "merchants", "login", "register", "settings", "support"
        };

        public MerchantMeController(KarumDbContext context, INotificationDeliveryService notificationService, IHubContext<RealtimeHub> hub, RealtimeMetricsService metrics)
        {
            _context = context;
            _notificationService = notificationService;
            _hub = hub;
            _metrics = metrics;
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
                        Source = o.Source.ToString(),
                        PaymentMethod = o.PaymentMethod.ToString(),
                        RetailerName = o.GuestShopName != "" ? o.GuestShopName : (o.Retailer != null ? o.Retailer.StoreName : ""),
                        RetailerPhone = o.GuestRetailerPhone != "" ? o.GuestRetailerPhone : (o.Retailer != null ? o.Retailer.PhoneNumber : ""),
                        RetailerFullName = o.GuestRetailerName != "" ? o.GuestRetailerName : (o.Retailer != null ? o.Retailer.FullName : ""),
                        RetailerNeighborhood = o.Retailer != null && o.Retailer.NeighborhoodZoneId.HasValue ? o.Retailer.NeighborhoodZoneId.Value.ToString() : "",
                        RetailerReputationScore = o.Retailer != null ? o.Retailer.ReputationScore : 0,
                        GuestArea = o.GuestArea,
                        GuestRetailerName = o.GuestRetailerName,
                        GuestShopName = o.GuestShopName,
                        GuestRetailerPhone = o.GuestRetailerPhone,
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
                await _hub.Clients.Group($"user:{order.RetailerId}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = newStatus.ToString() });
                _metrics.EventPublished("order.updated");
                await _hub.Clients.Group($"user:{order.RetailerId}").SendAsync("notification.created", new { orderId = order.Id, type = "StatusUpdate" });
                _metrics.EventPublished("notification.created");
                await _hub.Clients.Group($"user:{merchantId}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = newStatus.ToString() });
                _metrics.EventPublished("order.updated");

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

        [HttpGet("products/bulk-template")]
        public IActionResult GetBulkTemplate()
        {
            using var workbook = new XLWorkbook();
            var ws = workbook.Worksheets.Add("المنتجات");

            ws.RightToLeft = true;
            var headers = new[] { "اسم المنتج", "الوحدة", "السعر (د.ع)", "الفئة", "الكمية", "الحد الأدنى للطلب" };
            for (int i = 0; i < headers.Length; i++)
            {
                var cell = ws.Cell(1, i + 1);
                cell.Value = headers[i];
                cell.Style.Font.Bold = true;
                cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#B87333");
                cell.Style.Font.FontColor = XLColor.White;
            }

            // Example row
            ws.Cell(2, 1).Value = "زيت نباتي";
            ws.Cell(2, 2).Value = "كرتون";
            ws.Cell(2, 3).Value = 25000;
            ws.Cell(2, 4).Value = "زيوت وسمن";
            ws.Cell(2, 5).Value = 100;
            ws.Cell(2, 6).Value = 1;

            ws.Columns().AdjustToContents();

            using var stream = new MemoryStream();
            workbook.SaveAs(stream);
            stream.Position = 0;

            return File(stream.ToArray(), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                "كارم-قالب-المنتجات.xlsx");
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
                var updated = 0;
                var errors = new List<object>();

                using var stream = new MemoryStream();
                await file.CopyToAsync(stream);
                using var workbook = new XLWorkbook(stream);
                var ws = workbook.Worksheets.First();

                var existingProducts = await _context.Products
                    .Where(p => p.MerchantId == merchantId)
                    .ToListAsync();
                var existingMap = existingProducts.ToDictionary(p => p.NameAr.Trim().ToLower());

                foreach (var row in ws.RowsUsed().Skip(1))
                {
                    try
                    {
                        var nameAr = row.Cell(1).GetString()?.Trim();
                        if (string.IsNullOrWhiteSpace(nameAr)) continue;

                        var unitStr = row.Cell(2).GetString();
                        var unitMap = new Dictionary<string, ProductUnit>(StringComparer.OrdinalIgnoreCase)
                        {
                            ["حبة"] = ProductUnit.Piece, ["Piece"] = ProductUnit.Piece,
                            ["كرتون"] = ProductUnit.Carton, ["Carton"] = ProductUnit.Carton,
                            ["كيلو"] = ProductUnit.Kilogram, ["Kilogram"] = ProductUnit.Kilogram,
                            ["دزينة"] = ProductUnit.Dozen, ["Dozen"] = ProductUnit.Dozen,
                            ["صندوق"] = ProductUnit.Box, ["Box"] = ProductUnit.Box,
                        };
                        var unit = unitMap.TryGetValue(unitStr ?? "", out var u) ? u : ProductUnit.Piece;

                        row.Cell(3).TryGetValue<decimal>(out var priceIQD);
                        var category = row.Cell(4).GetString()?.Trim();
                        row.Cell(5).TryGetValue<int>(out var stock);
                        row.Cell(6).TryGetValue<int>(out var minQty);
                        if (minQty < 1) minQty = 1;

                        var key = nameAr.ToLower();
                        if (existingMap.TryGetValue(key, out var existing))
                        {
                            if (priceIQD > 0) existing.BasePriceIQD = priceIQD;
                            if (stock >= 0) existing.StockQuantity = stock;
                            if (!string.IsNullOrWhiteSpace(category)) existing.Category = category;
                            existing.Unit = unit;
                            existing.MinOrderQuantity = minQty;
                            existing.UpdatedAt = DateTime.UtcNow;
                            updated++;
                        }
                        else
                        {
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
                    }
                    catch (Exception rowEx)
                    {
                        errors.Add(new { row = row.RowNumber(), message = rowEx.Message });
                    }
                }

                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { created, updated, errors } });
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
                        firstOrderDate = g.Min(o => o.OrderDate),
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
                        firstOrderDate = g.firstOrderDate,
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
                        merchant.CatalogSlug,
                        CatalogMode = merchant.CatalogMode.ToString(),
                        merchant.IsCatalogActive,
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
                if (!string.IsNullOrWhiteSpace(request.City)) merchant.City = request.City.Trim();
                if (!string.IsNullOrEmpty(request.LogoUrl)) merchant.LogoUrl = request.LogoUrl;
                if (!string.IsNullOrEmpty(request.BannerUrl)) merchant.BannerUrl = request.BannerUrl;
                if (!string.IsNullOrEmpty(request.PhoneNumber)) merchant.PhoneNumber = request.PhoneNumber;
                if (!string.IsNullOrEmpty(request.WhatsAppNumber)) merchant.WhatsAppNumber = request.WhatsAppNumber;
                if (request.MinimumOrderValueIQD.HasValue && request.MinimumOrderValueIQD.Value >= 0)
                    merchant.MinimumOrderValueIQD = request.MinimumOrderValueIQD.Value;
                if (!string.IsNullOrWhiteSpace(request.CatalogSlug))
                {
                    var normalizedSlug = request.CatalogSlug.Trim().ToLowerInvariant();
                    if (normalizedSlug.Length < 3 || normalizedSlug.Length > 50)
                        return BadRequest(new { success = false, message = "invalid_catalog_slug_length" });
                    if (!CatalogSlugRegex.IsMatch(normalizedSlug))
                        return BadRequest(new { success = false, message = "invalid_catalog_slug_format" });
                    if (ReservedCatalogSlugs.Contains(normalizedSlug))
                        return BadRequest(new { success = false, message = "reserved_catalog_slug" });
                    var slugInUse = await _context.Merchants.AnyAsync(m =>
                        m.Id != merchantId && m.CatalogSlug.ToLower() == normalizedSlug);
                    if (slugInUse)
                        return BadRequest(new { success = false, message = "catalog_slug_in_use" });
                    merchant.CatalogSlug = normalizedSlug;
                }
                if (!string.IsNullOrWhiteSpace(request.CatalogMode))
                {
                    if (!Enum.TryParse<MerchantCatalogMode>(request.CatalogMode, true, out var mode))
                        return BadRequest(new { success = false, message = "invalid_catalog_mode" });
                    merchant.CatalogMode = mode;
                }
                if (request.IsCatalogActive.HasValue)
                    merchant.IsCatalogActive = request.IsCatalogActive.Value;
                if (request.DeliveryZones != null)
                {
                    var requested = request.DeliveryZones.Distinct().ToList();
                    var valid = await _context.DeliveryZones
                        .Where(z => z.IsActive && requested.Contains(z.Id))
                        .Select(z => z.Id)
                        .ToListAsync();

                    if (valid.Count != requested.Count)
                        return BadRequest(new { success = false, message = "بعض مناطق التوصيل غير صالحة" });

                    merchant.DeliveryZones = valid;
                }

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

        [HttpGet("orders/export")]
        public async Task<IActionResult> ExportOrders(
            [FromQuery] string? status = null,
            [FromQuery] string? startDate = null,
            [FromQuery] string? endDate = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                var query = _context.Orders
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems)
                    .Where(o => o.MerchantId == merchantId);

                if (!string.IsNullOrEmpty(status) && Enum.TryParse<OrderStatus>(status, true, out var parsedStatus))
                    query = query.Where(o => o.Status == parsedStatus);

                if (DateTime.TryParse(startDate, out var sd))
                    query = query.Where(o => o.OrderDate >= sd);

                if (DateTime.TryParse(endDate, out var ed))
                    query = query.Where(o => o.OrderDate <= ed.AddDays(1));

                var orders = await query.OrderByDescending(o => o.OrderDate).ToListAsync();

                using var workbook = new XLWorkbook();
                var ws = workbook.Worksheets.Add("الطلبات");
                ws.RightToLeft = true;

                // Header info
                ws.Cell(1, 1).Value = merchant.StoreName;
                ws.Cell(1, 1).Style.Font.Bold = true;
                ws.Cell(1, 1).Style.Font.FontSize = 14;
                ws.Cell(2, 1).Value = $"تاريخ التصدير: {DateTime.Now:yyyy/MM/dd}";
                ws.Cell(2, 1).Style.Font.FontColor = XLColor.Gray;

                var colHeaders = new[] { "رقم الطلب", "التاريخ", "اسم البقال", "المنطقة", "عدد المنتجات", "الإجمالي", "طريقة الدفع", "الحالة" };
                for (int i = 0; i < colHeaders.Length; i++)
                {
                    var cell = ws.Cell(4, i + 1);
                    cell.Value = colHeaders[i];
                    cell.Style.Font.Bold = true;
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#B87333");
                    cell.Style.Font.FontColor = XLColor.White;
                }

                var statusMap = new Dictionary<string, string>
                {
                    ["Pending"] = "قيد التأكيد", ["Accepted"] = "مقبول", ["Preparing"] = "قيد التجهيز",
                    ["OutForDelivery"] = "في الطريق", ["Delivered"] = "تم التسليم",
                    ["Cancelled"] = "ملغى", ["Disputed"] = "نزاع"
                };
                var payMap = new Dictionary<string, string>
                {
                    ["COD"] = "نقداً عند الاستلام", ["Credit"] = "آجل", ["Wallet"] = "محفظة كارم"
                };

                int row = 5;
                decimal grandTotal = 0;
                foreach (var o in orders)
                {
                    ws.Cell(row, 1).Value = o.OrderNumber;
                    ws.Cell(row, 2).Value = o.OrderDate.ToString("yyyy/MM/dd");
                    ws.Cell(row, 3).Value = o.Retailer?.StoreName ?? "";
                    ws.Cell(row, 4).Value = o.Retailer?.NeighborhoodZoneId?.ToString() ?? "";
                    ws.Cell(row, 5).Value = o.OrderItems.Count;
                    ws.Cell(row, 6).Value = (double)o.FinalTotalIQD;
                    ws.Cell(row, 6).Style.NumberFormat.Format = "#,##0";
                    ws.Cell(row, 7).Value = payMap.TryGetValue(o.PaymentMethod.ToString(), out var pm) ? pm : o.PaymentMethod.ToString();
                    ws.Cell(row, 8).Value = statusMap.TryGetValue(o.Status.ToString(), out var sm) ? sm : o.Status.ToString();
                    if (row % 2 == 0) ws.Row(row).Style.Fill.BackgroundColor = XLColor.FromHtml("#F9F6F1");
                    grandTotal += o.FinalTotalIQD;
                    row++;
                }

                // Footer totals row
                ws.Cell(row, 5).Value = "الإجمالي";
                ws.Cell(row, 5).Style.Font.Bold = true;
                ws.Cell(row, 6).Value = (double)grandTotal;
                ws.Cell(row, 6).Style.Font.Bold = true;
                ws.Cell(row, 6).Style.NumberFormat.Format = "#,##0";
                ws.Row(row).Style.Fill.BackgroundColor = XLColor.FromHtml("#F4F0E8");

                ws.Columns().AdjustToContents();

                using var stream = new MemoryStream();
                workbook.SaveAs(stream);
                var fileName = $"كارم-الطلبات-{DateTime.Now:yyyyMMdd}.xlsx";
                return File(stream.ToArray(), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", fileName);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("inventory/export")]
        public async Task<IActionResult> ExportInventory()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                var products = await _context.Products
                    .Where(p => p.MerchantId == merchantId)
                    .OrderBy(p => p.StockQuantity)
                    .ToListAsync();

                using var workbook = new XLWorkbook();
                var ws = workbook.Worksheets.Add("المخزون");
                ws.RightToLeft = true;

                ws.Cell(1, 1).Value = $"كشف المخزون — {merchant.StoreName}";
                ws.Cell(1, 1).Style.Font.Bold = true;
                ws.Cell(1, 1).Style.Font.FontSize = 14;
                ws.Cell(2, 1).Value = $"تاريخ التصدير: {DateTime.Now:yyyy/MM/dd HH:mm}";
                ws.Cell(2, 1).Style.Font.FontColor = XLColor.Gray;

                // Summary
                var total = products.Count;
                var outOfStock = products.Count(p => p.StockQuantity == 0);
                var critical = products.Count(p => p.StockQuantity > 0 && p.StockQuantity <= p.ReorderPoint);
                var healthy = total - outOfStock - critical;
                ws.Cell(3, 1).Value = $"إجمالي المنتجات: {total} | نفذت: {outOfStock} | حرج: {critical} | كافٍ: {healthy}";
                ws.Cell(3, 1).Style.Font.FontColor = XLColor.DarkGray;

                var colHeaders = new[] { "المنتج", "الفئة", "الوحدة", "المخزون الحالي", "المبيعات اليومية", "الأيام المتبقية", "الحالة", "نقطة إعادة الطلب" };
                for (int i = 0; i < colHeaders.Length; i++)
                {
                    var cell = ws.Cell(5, i + 1);
                    cell.Value = colHeaders[i];
                    cell.Style.Font.Bold = true;
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#B87333");
                    cell.Style.Font.FontColor = XLColor.White;
                }

                int row = 6;
                foreach (var p in products.OrderBy(p => p.StockQuantity == 0 ? 0 : p.StockQuantity <= p.ReorderPoint ? 1 : 2))
                {
                    ws.Cell(row, 1).Value = p.NameAr;
                    ws.Cell(row, 2).Value = p.Category;
                    ws.Cell(row, 3).Value = p.Unit.ToString();
                    ws.Cell(row, 4).Value = p.StockQuantity;
                    ws.Cell(row, 5).Value = (double)p.AverageDailySales;
                    ws.Cell(row, 6).Value = p.AverageDailySales > 0 ? (int)(p.StockQuantity / p.AverageDailySales) : 0;
                    string statusLabel;
                    XLColor rowColor;
                    if (p.StockQuantity == 0) { statusLabel = "نفد المخزون"; rowColor = XLColor.FromHtml("#FEE2E2"); }
                    else if (p.StockQuantity <= p.ReorderPoint) { statusLabel = "منخفض"; rowColor = XLColor.FromHtml("#FEF3C7"); }
                    else { statusLabel = "كافٍ"; rowColor = XLColor.FromHtml("#DCFCE7"); }
                    ws.Cell(row, 7).Value = statusLabel;
                    ws.Cell(row, 8).Value = p.ReorderPoint;
                    ws.Row(row).Style.Fill.BackgroundColor = rowColor;
                    row++;
                }

                ws.Columns().AdjustToContents();

                using var stream = new MemoryStream();
                workbook.SaveAs(stream);
                var fileName = $"كارم-المخزون-{DateTime.Now:yyyyMMdd}.xlsx";
                return File(stream.ToArray(), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", fileName);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("finances/export")]
        public async Task<IActionResult> ExportFinances([FromQuery] int? month = null, [FromQuery] int? year = null)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var merchantId = GetCurrentUserId();
                if (merchantId == Guid.Empty) return Unauthorized();

                var merchant = await _context.Merchants.FindAsync(merchantId);
                if (merchant == null) return NotFound();

                var now = DateTime.UtcNow;
                var m = month ?? now.Month;
                var y = year ?? now.Year;
                var from = new DateTime(y, m, 1, 0, 0, 0, DateTimeKind.Utc);
                var to = from.AddMonths(1);

                var orders = await _context.Orders
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems)
                    .Where(o => o.MerchantId == merchantId && o.OrderDate >= from && o.OrderDate < to)
                    .OrderBy(o => o.OrderDate)
                    .ToListAsync();

                var delivered = orders.Where(o => o.Status == OrderStatus.Delivered).ToList();
                var totalRevenue = delivered.Sum(o => o.FinalTotalIQD);
                var commission = totalRevenue * CommissionRate;
                var netProfit = totalRevenue - commission;

                var pendingCredit = await _context.Orders
                    .Where(o => o.MerchantId == merchantId && o.PaymentMethod == PaymentMethod.Credit && o.PaymentStatus == PaymentStatus.Pending)
                    .SumAsync(o => (decimal?)o.FinalTotalIQD) ?? 0m;

                var arabicMonths = new[] { "يناير","فبراير","مارس","أبريل","مايو","يونيو","يوليو","أغسطس","سبتمبر","أكتوبر","نوفمبر","ديسمبر" };
                var monthName = arabicMonths[m - 1];

                using var workbook = new XLWorkbook();

                // Sheet 1 — Summary
                var ws1 = workbook.Worksheets.Add("ملخص الشهر");
                ws1.RightToLeft = true;
                ws1.Cell(1, 1).Value = $"كشف حساب — {merchant.StoreName}";
                ws1.Cell(1, 1).Style.Font.Bold = true; ws1.Cell(1, 1).Style.Font.FontSize = 14;
                ws1.Cell(2, 1).Value = $"الفترة: {monthName} {y}";
                ws1.Cell(2, 1).Style.Font.FontColor = XLColor.Gray;
                ws1.Cell(3, 1).Value = $"تاريخ الإصدار: {DateTime.Now:yyyy/MM/dd HH:mm}";
                ws1.Cell(3, 1).Style.Font.FontColor = XLColor.Gray;

                var summaryRows = new[]
                {
                    ("إجمالي الإيرادات", totalRevenue),
                    ("عمولة كارم (2٪)", commission),
                    ("صافي الربح", netProfit),
                    ("مبالغ الآجل المستحقة", pendingCredit),
                };
                for (int i = 0; i < summaryRows.Length; i++)
                {
                    ws1.Cell(5 + i, 1).Value = summaryRows[i].Item1;
                    ws1.Cell(5 + i, 1).Style.Font.Bold = true;
                    ws1.Cell(5 + i, 2).Value = (double)summaryRows[i].Item2;
                    ws1.Cell(5 + i, 2).Style.NumberFormat.Format = "#,##0";
                    ws1.Cell(5 + i, 3).Value = "د.ع";
                }
                ws1.Cell(5, 1).Style.Fill.BackgroundColor = XLColor.FromHtml("#DCFCE7");
                ws1.Cell(5, 2).Style.Fill.BackgroundColor = XLColor.FromHtml("#DCFCE7");
                ws1.Cell(6, 1).Style.Fill.BackgroundColor = XLColor.FromHtml("#FEE2E2");
                ws1.Cell(6, 2).Style.Fill.BackgroundColor = XLColor.FromHtml("#FEE2E2");
                ws1.Cell(9, 1).Value = $"عدد الطلبات الكلي: {orders.Count}";
                ws1.Cell(10, 1).Value = $"عدد الطلبات المكتملة: {delivered.Count}";
                ws1.Cell(11, 1).Value = orders.Count > 0 ? $"متوسط قيمة الطلب: {(double)(orders.Average(o => o.FinalTotalIQD)):N0} د.ع" : "متوسط قيمة الطلب: —";
                ws1.Columns().AdjustToContents();

                // Sheet 2 — Order Details
                var ws2 = workbook.Worksheets.Add("تفاصيل الطلبات");
                ws2.RightToLeft = true;
                var h2 = new[] { "رقم الطلب", "التاريخ", "البقال", "الإجمالي", "العمولة", "الصافي", "طريقة الدفع", "حالة الدفع" };
                for (int i = 0; i < h2.Length; i++)
                {
                    var cell = ws2.Cell(1, i + 1);
                    cell.Value = h2[i];
                    cell.Style.Font.Bold = true;
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#B87333");
                    cell.Style.Font.FontColor = XLColor.White;
                }
                int r2 = 2;
                var payMapF = new Dictionary<string, string> { ["COD"] = "نقداً", ["Credit"] = "آجل", ["Wallet"] = "محفظة" };
                var payStatusMap = new Dictionary<string, string> { ["Pending"] = "معلق", ["Paid"] = "مدفوع", ["Overdue"] = "متأخر" };
                foreach (var o in orders)
                {
                    var comm = o.FinalTotalIQD * CommissionRate;
                    ws2.Cell(r2, 1).Value = o.OrderNumber;
                    ws2.Cell(r2, 2).Value = o.OrderDate.ToString("yyyy/MM/dd");
                    ws2.Cell(r2, 3).Value = o.Retailer?.StoreName ?? "";
                    ws2.Cell(r2, 4).Value = (double)o.FinalTotalIQD;
                    ws2.Cell(r2, 4).Style.NumberFormat.Format = "#,##0";
                    ws2.Cell(r2, 5).Value = (double)comm;
                    ws2.Cell(r2, 5).Style.NumberFormat.Format = "#,##0";
                    ws2.Cell(r2, 6).Value = (double)(o.FinalTotalIQD - comm);
                    ws2.Cell(r2, 6).Style.NumberFormat.Format = "#,##0";
                    ws2.Cell(r2, 7).Value = payMapF.TryGetValue(o.PaymentMethod.ToString(), out var pm2) ? pm2 : o.PaymentMethod.ToString();
                    ws2.Cell(r2, 8).Value = payStatusMap.TryGetValue(o.PaymentStatus.ToString(), out var ps) ? ps : o.PaymentStatus.ToString();
                    if (o.PaymentStatus == PaymentStatus.Overdue) ws2.Row(r2).Style.Fill.BackgroundColor = XLColor.FromHtml("#FEE2E2");
                    r2++;
                }
                ws2.Columns().AdjustToContents();

                // Sheet 3 — Credit
                var creditOrders = await _context.Orders
                    .Include(o => o.Retailer)
                    .Where(o => o.MerchantId == merchantId && o.PaymentMethod == PaymentMethod.Credit && o.PaymentStatus == PaymentStatus.Pending)
                    .OrderBy(o => o.OrderDate)
                    .ToListAsync();

                var ws3 = workbook.Worksheets.Add("مبالغ الآجل");
                ws3.RightToLeft = true;
                var h3 = new[] { "البقال", "المبلغ", "تاريخ الطلب", "أيام التأخير", "الحالة" };
                for (int i = 0; i < h3.Length; i++)
                {
                    var cell = ws3.Cell(1, i + 1);
                    cell.Value = h3[i];
                    cell.Style.Font.Bold = true;
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#B87333");
                    cell.Style.Font.FontColor = XLColor.White;
                }
                int r3 = 2;
                foreach (var o in creditOrders)
                {
                    var daysOverdue = (int)(DateTime.UtcNow - o.OrderDate.AddDays(30)).TotalDays;
                    ws3.Cell(r3, 1).Value = o.Retailer?.StoreName ?? "";
                    ws3.Cell(r3, 2).Value = (double)o.FinalTotalIQD;
                    ws3.Cell(r3, 2).Style.NumberFormat.Format = "#,##0";
                    ws3.Cell(r3, 3).Value = o.OrderDate.ToString("yyyy/MM/dd");
                    ws3.Cell(r3, 4).Value = Math.Max(0, daysOverdue);
                    ws3.Cell(r3, 5).Value = daysOverdue > 0 ? "متأخر" : "في المهلة";
                    if (daysOverdue > 0) ws3.Row(r3).Style.Fill.BackgroundColor = XLColor.FromHtml("#FEE2E2");
                    r3++;
                }
                ws3.Columns().AdjustToContents();

                using var stream = new MemoryStream();
                workbook.SaveAs(stream);
                var fileName = $"كارم-كشف-الحساب-{monthName}-{y}.xlsx";
                return File(stream.ToArray(), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", fileName);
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
        public string? City { get; set; }
        public string? LogoUrl { get; set; }
        public string? BannerUrl { get; set; }
        public string? PhoneNumber { get; set; }
        public string? WhatsAppNumber { get; set; }
        public string? CatalogSlug { get; set; }
        public string? CatalogMode { get; set; }
        public bool? IsCatalogActive { get; set; }
        public decimal? MinimumOrderValueIQD { get; set; }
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
