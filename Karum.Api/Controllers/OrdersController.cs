using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Hubs;
using Karum.Api.Models;
using Karum.Api.Services;
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Diagnostics;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace Karum.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class OrdersController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly INotificationDeliveryService _notificationService;
        private readonly IHubContext<RealtimeHub> _hub;
        private readonly RealtimeMetricsService _metrics;
        private readonly IdempotencyService _idempotency;

        public OrdersController(KarumDbContext context, INotificationDeliveryService notificationService, IHubContext<RealtimeHub> hub, RealtimeMetricsService metrics, IdempotencyService idempotency)
        {
            _context = context;
            _notificationService = notificationService;
            _hub = hub;
            _metrics = metrics;
            _idempotency = idempotency;
        }

        [HttpPost]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> SubmitOrder([FromBody] OrderSubmitDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (request == null || request.Items == null || !request.Items.Any())
                    return BadRequest(new { success = false, message = "السلة فارغة" });

                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty)
                    return Unauthorized(new { success = false, message = "يرجى تسجيل الدخول" });
                if (!IsRetailer())
                    return Forbid();

                var idemKey = Request.Headers["X-Idempotency-Key"].FirstOrDefault();
                if (!string.IsNullOrWhiteSpace(idemKey))
                {
                    if (_idempotency.IsDuplicate($"checkout:{retailerId}:{idemKey.Trim()}", TimeSpan.FromMinutes(3)))
                        return Conflict(new { success = false, message = "تم استلام نفس الطلب مسبقاً" });
                }

                var retailer = await _context.Retailers.FirstOrDefaultAsync(r => r.Id == retailerId);
                if (retailer == null)
                    return Unauthorized(new { success = false, message = "session_expired" });

                if (string.IsNullOrWhiteSpace(retailer.StoreName) ||
                    string.IsNullOrWhiteSpace(retailer.PhoneNumber) ||
                    (string.IsNullOrWhiteSpace(retailer.City) && string.IsNullOrWhiteSpace(retailer.Address)))
                {
                    return BadRequest(new
                    {
                        success = false,
                        message = "بيانات الحساب غير مكتملة. يرجى استكمال اسم المتجر والهاتف والعنوان قبل إتمام الطلب"
                    });
                }

                if (retailer.VerificationStatus != VerificationStatus.Verified &&
                    retailer.VerificationStatus != VerificationStatus.Premium)
                {
                    return BadRequest(new
                    {
                        success = false,
                        message = "الحساب غير موثّق بعد. لا يمكن إتمام الطلب قبل التوثيق"
                    });
                }

                var merchant = await _context.Merchants.FindAsync(request.MerchantId);
                if (merchant == null || !merchant.IsActive)
                    return BadRequest(new { success = false, message = "التاجر غير موجود" });

                var retailerZoneId = retailer.NeighborhoodZoneId;

                if (!retailerZoneId.HasValue)
                    return BadRequest(new { success = false, message = "يرجى تحديد منطقتك أولاً قبل إتمام الطلب" });

                if (request.DeliveryZoneId.HasValue && request.DeliveryZoneId.Value != retailerZoneId.Value)
                    return BadRequest(new { success = false, message = "منطقة التوصيل لا تطابق منطقة حسابك" });

                if (merchant.DeliveryZones == null || !merchant.DeliveryZones.Contains(retailerZoneId.Value))
                    return BadRequest(new { success = false, message = "هذا الموزع لا يوصل إلى منطقتك حالياً" });

                var exchangeRate = await GetExchangeRateAsync();
                var productIds = request.Items.Select(i => i.ProductId).ToList();
                var products = await _context.Products
                    .Include(p => p.PriceTiers)
                    .Where(p => productIds.Contains(p.Id) && p.IsActive)
                    .ToListAsync();

                if (products.Count != productIds.Count)
                    return BadRequest(new { success = false, message = "بعض المنتجات غير متوفرة" });

                if (products.Any(p => p.MerchantId != request.MerchantId))
                    return BadRequest(new { success = false, message = "لا يمكن الطلب من أكثر من تاجر في نفس الوقت" });

                foreach (var item in request.Items)
                {
                    var product = products.First(p => p.Id == item.ProductId);
                    if (item.Quantity <= 0)
                        return BadRequest(new { success = false, message = $"الكمية غير صالحة للمنتج {product.NameAr}" });
                    if (item.Quantity < product.MinOrderQuantity)
                        return BadRequest(new
                        {
                            success = false,
                            message = $"الحد الأدنى لطلب {product.NameAr} هو {product.MinOrderQuantity}"
                        });
                    if (product.StockQuantity < item.Quantity)
                        return BadRequest(new
                        {
                            success = false,
                            message = $"الكمية المطلوبة من {product.NameAr} غير متوفرة. المتوفر: {product.StockQuantity}"
                        });
                }

                var order = new Order
                {
                    MerchantId = request.MerchantId,
                    RetailerId = retailerId,
                    OrderDate = DateTime.UtcNow,
                    Status = OrderStatus.Pending,
                    ExchangeRateAtCheckout = exchangeRate,
                    DeliveryZoneId = request.DeliveryZoneId ?? retailerZoneId,
                    DeliveryAddress = request.DeliveryAddress ?? "",
                    Notes = request.Notes ?? "",
                    ScheduledDeliveryDate = request.ScheduledDeliveryDate
                };

                var now = DateTime.UtcNow;
                var activePromos = await _context.Promotions
                    .Where(p => productIds.Contains(p.ProductId) && p.IsActive
                        && p.StartsAt <= now && p.EndsAt >= now
                        && (p.MaxRedemptions == null || p.RedeemedCount < p.MaxRedemptions))
                    .ToListAsync();

                decimal totalIQD = 0m;
                foreach (var item in request.Items)
                {
                    var product = products.First(p => p.Id == item.ProductId);
                    decimal basePriceIQD = product.BasePriceIQD > 0 ? product.BasePriceIQD : product.BasePriceUSD * exchangeRate;

                    var tier = product.PriceTiers
                        .Where(t => item.Quantity >= t.MinQuantity)
                        .OrderByDescending(t => t.MinQuantity)
                        .FirstOrDefault();
                    if (tier != null) basePriceIQD = tier.PriceIQD;

                    var promo = activePromos.FirstOrDefault(p => p.ProductId == item.ProductId);
                    if (promo != null)
                    {
                        basePriceIQD = promo.DiscountType == DiscountType.Percentage
                            ? basePriceIQD * (1 - promo.DiscountValue / 100)
                            : Math.Max(0, basePriceIQD - promo.DiscountValue);
                        promo.RedeemedCount++;
                    }

                    var subtotal = basePriceIQD * item.Quantity;
                    totalIQD += subtotal;

                    order.OrderItems.Add(new OrderItem
                    {
                        ProductId = item.ProductId,
                        ProductName = product.NameAr,
                        Unit = product.Unit,
                        Quantity = item.Quantity,
                        RequestedQuantity = item.Quantity,
                        FulfilledQuantity = item.Quantity,
                        UnitPriceIQD = basePriceIQD,
                        SubtotalIQD = subtotal,
                        LockedPriceUSD = basePriceIQD / exchangeRate
                    });
                }

                order.TotalAmountIQD = totalIQD;

                if (totalIQD < merchant.MinimumOrderValueIQD)
                    return BadRequest(new
                    {
                        success = false,
                        message = $"الحد الأدنى للطلب {merchant.MinimumOrderValueIQD:N0} د.ع. مجموعك: {totalIQD:N0} د.ع",
                        minimumIQD = merchant.MinimumOrderValueIQD,
                        currentTotalIQD = totalIQD
                    });

                decimal finalBillIQD = totalIQD;

                if (request.UseWalletBalance)
                {
                    var wallet = await _context.Wallets.FirstOrDefaultAsync(w => w.UserId == retailerId);
                    if (wallet != null && wallet.BalanceIQD > 0)
                    {
                        var deduction = Math.Min(finalBillIQD, wallet.BalanceIQD);
                        finalBillIQD -= deduction;
                        wallet.BalanceIQD -= deduction;
                        wallet.LastUpdatedAt = DateTime.UtcNow;
                        _context.WalletTransactions.Add(new WalletTransaction
                        {
                            WalletId = wallet.Id,
                            Type = WalletTransactionType.Debit,
                            AmountIQD = deduction,
                            BalanceAfterIQD = wallet.BalanceIQD,
                            SourceType = WalletSourceType.AdminCredit,
                            Notes = $"خصم من الطلب"
                        });
                    }
                }

                if (string.IsNullOrWhiteSpace(request.PaymentMethod))
                    return BadRequest(new
                    {
                        success = false,
                        message = "حقل طريقة الدفع مطلوب. القيم المقبولة: COD، Credit، Wallet"
                    });

                if (!Enum.TryParse<PaymentMethod>(request.PaymentMethod, true, out var paymentMethod))
                    return BadRequest(new
                    {
                        success = false,
                        message = $"طريقة الدفع '{request.PaymentMethod}' غير صحيحة. القيم المقبولة: COD، Credit، Wallet"
                    });

                order.PaymentMethod = paymentMethod;

                if (paymentMethod == PaymentMethod.Credit)
                {
                    var credit = await _context.RetailerCredits.FirstOrDefaultAsync(c => c.RetailerId == retailerId);
                    if (credit == null)
                        return BadRequest(new { success = false, message = "حساب الائتمان غير مفعّل" });

                    var available = credit.CreditLimitIQD - credit.UsedCreditIQD;
                    if (finalBillIQD > available)
                        return BadRequest(new
                        {
                            success = false,
                            message = $"رصيد الائتمان غير كافٍ. المتاح: {available:N0} د.ع"
                        });

                    credit.UsedCreditIQD += finalBillIQD;
                    credit.LastUpdatedAt = DateTime.UtcNow;

                    _context.CreditTransactions.Add(new CreditTransaction
                    {
                        RetailerId = retailerId,
                        OrderId = order.Id,
                        Type = CreditTransactionType.Debit,
                        AmountIQD = finalBillIQD,
                        BalanceAfterIQD = credit.UsedCreditIQD,
                        Notes = "ائتمان للطلب"
                    });

                    _context.RepaymentSchedules.Add(new RepaymentSchedule
                    {
                        RetailerId = retailerId,
                        OrderId = order.Id,
                        AmountIQD = finalBillIQD,
                        DueDate = DateTime.UtcNow.AddDays(14),
                        Status = RepaymentStatus.Pending
                    });
                }

                order.FinalTotalIQD = finalBillIQD;

                order.OrderNumber = GenerateOrderNumber();

                foreach (var item in request.Items)
                {
                    var product = products.First(p => p.Id == item.ProductId);
                    product.StockQuantity = Math.Max(0, product.StockQuantity - item.Quantity);
                }

                foreach (var item in request.Items)
                {
                    var history = await _context.RetailerProductHistories
                        .FirstOrDefaultAsync(h => h.RetailerId == retailerId && h.ProductId == item.ProductId);

                    if (history == null)
                    {
                        _context.RetailerProductHistories.Add(new RetailerProductHistory
                        {
                            RetailerId = retailerId,
                            ProductId = item.ProductId,
                            LastOrderedDate = DateTime.UtcNow,
                            AverageOrderIntervalDays = 30,
                            AverageQuantity = item.Quantity,
                            TotalOrderCount = 1
                        });
                    }
                    else
                    {
                        var daysSinceLast = (DateTime.UtcNow - history.LastOrderedDate).TotalDays;
                        history.AverageOrderIntervalDays = (history.AverageOrderIntervalDays * history.TotalOrderCount + (decimal)daysSinceLast)
                            / (history.TotalOrderCount + 1);
                        history.AverageQuantity = (history.AverageQuantity * history.TotalOrderCount + item.Quantity)
                            / (history.TotalOrderCount + 1);
                        history.TotalOrderCount++;
                        history.LastOrderedDate = DateTime.UtcNow;
                    }
                }

                await using var tx = await _context.Database.BeginTransactionAsync();
                _context.Orders.Add(order);

                _context.Notifications.Add(new Notification
                {
                    UserId = merchant.Id,
                    Title = "طلب جديد",
                    Body = $"طلب جديد بقيمة {finalBillIQD:N0} د.ع",
                    Type = NotificationType.NewOrder,
                    RelatedEntityId = order.Id.ToString(),
                    RelatedEntityType = "Order"
                });

                await _context.SaveChangesAsync();

                await _notificationService.SendNotificationAsync(merchant.Id, "طلب جديد",
                    $"طلب جديد بقيمة {finalBillIQD:N0} د.ع", NotificationType.NewOrder, order.Id.ToString());
                await _hub.Clients.Group($"user:{retailerId}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = order.Status.ToString() });
                _metrics.EventPublished("order.updated");
                await _hub.Clients.Group($"user:{merchant.Id}").SendAsync("order.updated", new { orderId = order.Id, orderNumber = order.OrderNumber, status = order.Status.ToString() });
                _metrics.EventPublished("order.updated");
                await _hub.Clients.Group($"user:{merchant.Id}").SendAsync("notification.created", new { orderId = order.Id, type = "NewOrder" });
                _metrics.EventPublished("notification.created");

                // Award points: 100 points per 50,000 IQD spent
                const decimal pointsPerIQD = 100m / 50000m;
                var pointsEarned = (int)Math.Floor(finalBillIQD * pointsPerIQD);
                int newPointsBalance = 0;
                if (pointsEarned > 0)
                {
                    var points = await _context.RetailerPoints.FirstOrDefaultAsync(p => p.RetailerId == retailerId);
                    if (points == null)
                    {
                        points = new RetailerPoints { RetailerId = retailerId, Balance = 0, NextRewardThreshold = 500 };
                        _context.RetailerPoints.Add(points);
                    }
                    points.Balance += pointsEarned;
                    points.LastUpdatedAt = DateTime.UtcNow;
                    newPointsBalance = points.Balance;
                    _context.PointsTransactions.Add(new PointsTransaction
                    {
                        RetailerId = retailerId,
                        OrderId = order.Id,
                        Type = PointsTransactionType.Earned,
                        Points = pointsEarned,
                        Description = $"طلب {order.OrderNumber}"
                    });
                }
                await _context.SaveChangesAsync();
                await tx.CommitAsync();

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        orderId = order.Id,
                        orderNumber = order.OrderNumber,
                        totalIQD = order.TotalAmountIQD,
                        finalTotalIQD = order.FinalTotalIQD,
                        pointsEarned,
                        newPointsBalance
                    },
                    message = "تم إرسال طلبك بنجاح"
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
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetMyOrderStats()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty) return Unauthorized();

                var now = DateTime.UtcNow;
                var monthStart = new DateTime(now.Year, now.Month, 1, 0, 0, 0, DateTimeKind.Utc);

                var totalOrders = await _context.Orders.CountAsync(o => o.RetailerId == retailerId);
                var thisMonthOrders = await _context.Orders.CountAsync(o => o.RetailerId == retailerId && o.OrderDate >= monthStart);

                // Savings = sum of (totalAmount - finalTotal) for all orders where wallet was used or tiers applied
                var totalSavingsIQD = await _context.Orders
                    .Where(o => o.RetailerId == retailerId)
                    .SumAsync(o => (decimal?)(o.TotalAmountIQD - o.FinalTotalIQD)) ?? 0m;

                // Active orders count
                var activeOrders = await _context.Orders.CountAsync(o =>
                    o.RetailerId == retailerId &&
                    o.Status != OrderStatus.Delivered &&
                    o.Status != OrderStatus.Cancelled);

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        totalOrders,
                        thisMonthOrders,
                        totalSavingsIQD = Math.Max(0, totalSavingsIQD),
                        activeOrders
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

        [HttpGet("me")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetMyOrders(
            [FromQuery] string? status = null,
            [FromQuery] int page = 1,
            [FromQuery] int pageSize = 20)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();
                if (retailerId == Guid.Empty)
                    return Unauthorized();

                var query = _context.Orders.Where(o => o.RetailerId == retailerId);

                if (!string.IsNullOrEmpty(status) && Enum.TryParse<OrderStatus>(status, true, out var parsedStatus))
                    query = query.Where(o => o.Status == parsedStatus);

                var total = await query.CountAsync();

                var orders = await query
                    .Include(o => o.Merchant)
                    .Include(o => o.OrderItems).ThenInclude(oi => oi.Product)
                    .OrderByDescending(o => o.OrderDate)
                    .Skip((page - 1) * pageSize)
                    .Take(pageSize)
                    .Select(o => new
                    {
                        o.Id,
                        o.OrderNumber,
                        o.OrderDate,
                        o.TotalAmountIQD,
                        o.FinalTotalIQD,
                        Status = o.Status.ToString(),
                        o.StatusUpdatedAt,
                        PaymentMethod = o.PaymentMethod.ToString(),
                        PaymentStatus = o.PaymentStatus.ToString(),
                        MerchantName = o.Merchant != null ? o.Merchant.StoreName : "",
                        MerchantLogoUrl = o.Merchant != null ? o.Merchant.LogoUrl : "",
                        ItemCount = o.OrderItems.Count,
                        Items = o.OrderItems.Select(oi => new
                        {
                            oi.ProductId,
                            oi.ProductName,
                            Unit = oi.Unit.ToString(),
                            oi.Quantity,
                            oi.UnitPriceIQD,
                            oi.SubtotalIQD,
                            ImageUrl = oi.Product != null ? oi.Product.ImageUrl : ""
                        })
                    })
                    .ToListAsync();

                return Ok(new
                {
                    success = true,
                    data = orders,
                    pagination = new { page, pageSize, total }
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

        [HttpGet("{id}")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> GetOrder(Guid id)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var userId = GetCurrentUserId();

                var order = await _context.Orders
                    .Include(o => o.Merchant)
                    .Include(o => o.Retailer)
                    .Include(o => o.OrderItems).ThenInclude(oi => oi.Product)
                    .FirstOrDefaultAsync(o => o.Id == id);

                if (order == null)
                    return NotFound(new { success = false, message = "الطلب غير موجود" });

                if (order.RetailerId != userId && order.MerchantId != userId)
                    return Forbid();

                var statusTimeline = BuildStatusTimeline(order);

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        order.Id,
                        order.OrderNumber,
                        order.OrderDate,
                        order.TotalAmountIQD,
                        order.FinalTotalIQD,
                        order.ExchangeRateAtCheckout,
                        Status = order.Status.ToString(),
                        order.StatusUpdatedAt,
                        PaymentMethod = order.PaymentMethod.ToString(),
                        PaymentStatus = order.PaymentStatus.ToString(),
                        order.DeliveryAddress,
                        order.ScheduledDeliveryDate,
                        order.ActualDeliveryDate,
                        order.Notes,
                        order.CancellationReason,
                        Merchant = order.Merchant == null ? null : new
                        {
                            order.Merchant.Id,
                            order.Merchant.StoreName,
                            order.Merchant.LogoUrl,
                            order.Merchant.PhoneNumber
                        },
                        Items = order.OrderItems.Select(oi => new
                        {
                            oi.Id,
                            oi.ProductId,
                            oi.ProductName,
                            Unit = oi.Unit.ToString(),
                            oi.Quantity,
                            oi.FulfilledQuantity,
                            oi.UnitPriceIQD,
                            oi.SubtotalIQD,
                            ImageUrl = oi.Product?.ImageUrl ?? ""
                        }),
                        statusTimeline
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

        [HttpPost("{id}/dispute")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> RaiseDispute(Guid id, [FromBody] DisputeDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var userId = GetCurrentUserId();
                var order = await _context.Orders.FindAsync(id);
                if (order == null) return NotFound(new { success = false, message = "الطلب غير موجود" });
                if (order.RetailerId != userId) return Forbid();

                if (!Enum.TryParse<DisputeType>(request.Type, true, out var disputeType))
                    return BadRequest(new { success = false, message = "نوع الشكوى غير صحيح" });

                var dispute = new Dispute
                {
                    OrderId = id,
                    RaisedByUserId = userId,
                    Type = disputeType,
                    Description = request.Description,
                    PhotoUrl = request.PhotoUrl,
                    Status = DisputeStatus.Open
                };

                order.Status = OrderStatus.Disputed;
                _context.Disputes.Add(dispute);
                await _context.SaveChangesAsync();

                return Ok(new { success = true, data = new { disputeId = dispute.Id }, message = "تم إرسال الشكوى" });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("quick-reorder")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> QuickReorder([FromBody] QuickReorderDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var retailerId = GetCurrentUserId();

                var originalOrder = await _context.Orders
                    .Include(o => o.OrderItems).ThenInclude(oi => oi.Product)
                    .FirstOrDefaultAsync(o => o.Id == request.OriginalOrderId && o.RetailerId == retailerId);

                if (originalOrder == null)
                    return NotFound(new { success = false, message = "الطلب الأصلي غير موجود" });

                var exchangeRate = await GetExchangeRateAsync();

                var cartItems = new List<object>();
                var outOfStock = new List<string>();

                foreach (var item in originalOrder.OrderItems)
                {
                    if (item.Product == null || !item.Product.IsActive)
                    {
                        outOfStock.Add(item.ProductName);
                        continue;
                    }

                    if (item.Product.StockQuantity < item.Quantity)
                        outOfStock.Add($"{item.ProductName} (متوفر: {item.Product.StockQuantity})");

                    var basePriceIQD = item.Product.BasePriceIQD > 0
                        ? item.Product.BasePriceIQD
                        : item.Product.BasePriceUSD * exchangeRate;

                    cartItems.Add(new
                    {
                        productId = item.ProductId,
                        productName = item.ProductName,
                        quantity = item.Quantity,
                        unitPriceIQD = basePriceIQD,
                        subtotalIQD = basePriceIQD * item.Quantity,
                        imageUrl = item.Product.ImageUrl,
                        inStock = item.Product.StockQuantity >= item.Quantity
                    });
                }

                return Ok(new
                {
                    success = true,
                    data = new
                    {
                        merchantId = originalOrder.MerchantId,
                        items = cartItems,
                        outOfStockItems = outOfStock,
                        deliveryZoneId = originalOrder.DeliveryZoneId,
                        deliveryAddress = originalOrder.DeliveryAddress
                    },
                    message = "تم تحميل سلة الطلب السابق"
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

        private static string GenerateOrderNumber()
        {
            var datePart = DateTime.UtcNow.ToString("yyyyMMdd");
            var token = Guid.NewGuid().ToString("N")[..8].ToUpperInvariant();
            return $"KRM-{datePart}-{token}";
        }

        private static object[] BuildStatusTimeline(Order order)
        {
            var timeline = new List<object>();
            timeline.Add(new { status = "Pending", label = "تم الاستلام", timestamp = order.OrderDate });
            if (order.Status >= OrderStatus.Accepted)
                timeline.Add(new { status = "Accepted", label = "تم القبول", timestamp = order.StatusUpdatedAt });
            if (order.Status >= OrderStatus.Preparing)
                timeline.Add(new { status = "Preparing", label = "قيد التجهيز", timestamp = order.StatusUpdatedAt });
            if (order.Status >= OrderStatus.OutForDelivery)
                timeline.Add(new { status = "OutForDelivery", label = "في الطريق إليك", timestamp = order.StatusUpdatedAt });
            if (order.Status == OrderStatus.Delivered)
                timeline.Add(new { status = "Delivered", label = "تم التسليم", timestamp = order.ActualDeliveryDate ?? order.StatusUpdatedAt });
            if (order.Status == OrderStatus.Cancelled)
                timeline.Add(new { status = "Cancelled", label = "ملغي", timestamp = order.StatusUpdatedAt });
            return timeline.ToArray();
        }
    }

    // ── DTOs ───────────────────────────────────────────────────────────────────
    public class OrderSubmitDto
    {
        public Guid MerchantId { get; set; }
        public List<OrderItemDto> Items { get; set; } = new();
        public string? PaymentMethod { get; set; }
        public int? DeliveryZoneId { get; set; }
        public string? DeliveryAddress { get; set; }
        public string? Notes { get; set; }
        public DateTime? ScheduledDeliveryDate { get; set; }
        public bool UseWalletBalance { get; set; }
    }

    public class OrderItemDto
    {
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
    }

    public class DisputeDto
    {
        public string Type { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string? PhotoUrl { get; set; }
    }

    public class QuickReorderDto
    {
        public Guid OriginalOrderId { get; set; }
    }
}
