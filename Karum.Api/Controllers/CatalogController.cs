using Karum.Api.Data;
using Karum.Api.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Services;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.AspNetCore.Authorization;
using System.Security.Claims;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/catalog")]
    public class CatalogController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly IConfiguration _configuration;
        private readonly INotificationDeliveryService _notificationService;
        private readonly IdempotencyService _idempotencyService;
        private static readonly Regex CatalogSlugRegex = new("^[a-z0-9]+(?:-[a-z0-9]+)*$", RegexOptions.Compiled);

        public CatalogController(
            KarumDbContext context,
            IConfiguration configuration,
            INotificationDeliveryService notificationService,
            IdempotencyService idempotencyService)
        {
            _context = context;
            _configuration = configuration;
            _notificationService = notificationService;
            _idempotencyService = idempotencyService;
        }

        [HttpGet("{merchantSlug}")]
        public async Task<IActionResult> GetCatalogBySlug(string merchantSlug)
        {
            if (!IsPrivateCatalogEnabled())
                return NotFound(new { success = false, message = "private_catalog_disabled" });

            var slug = NormalizeSlug(merchantSlug);
            if (string.IsNullOrWhiteSpace(slug) || !IsValidSlug(slug))
                return BadRequest(new { success = false, message = "invalid_slug" });

            var merchant = await _context.Merchants
                .Where(m => m.IsActive && m.IsCatalogActive)
                .FirstOrDefaultAsync(m => m.CatalogSlug.ToLower() == slug);

            if (merchant == null)
                return NotFound(new { success = false, message = "merchant_not_found" });

            var products = await _context.Products
                .Where(p => p.MerchantId == merchant.Id && p.IsActive)
                .OrderByDescending(p => p.IsFeatured)
                .ThenByDescending(p => p.CreatedAt)
                .Select(p => new
                {
                    p.Id,
                    p.NameAr,
                    p.NameEn,
                    p.Description,
                    p.ImageUrl,
                    p.Category,
                    Unit = p.Unit.ToString(),
                    p.MinOrderQuantity,
                    p.StockQuantity,
                    p.ReorderPoint,
                    p.BasePriceIQD,
                    p.BasePriceUSD,
                    availability = p.StockQuantity <= 0 ? "unavailable"
                        : p.StockQuantity <= p.ReorderPoint ? "low_stock"
                        : "available"
                })
                .ToListAsync();

            return Ok(new
            {
                success = true,
                data = new
                {
                    merchant = new
                    {
                        merchant.Id,
                        merchant.StoreName,
                        merchant.LogoUrl,
                        merchant.BannerUrl,
                        merchant.WhatsAppNumber,
                        merchant.MinimumOrderValueIQD,
                        catalogSlug = merchant.CatalogSlug,
                        catalogMode = merchant.CatalogMode.ToString()
                    },
                    products
                }
            });
        }

        [HttpPost("{merchantSlug}/orders")]
        [EnableRateLimiting("catalog-order-submit")]
        public async Task<IActionResult> SubmitCatalogOrder(string merchantSlug, [FromBody] CatalogOrderSubmitDto request)
        {
            if (!IsPrivateCatalogEnabled())
                return NotFound(new { success = false, message = "private_catalog_disabled" });

            var slug = NormalizeSlug(merchantSlug);
            if (string.IsNullOrWhiteSpace(slug) || !IsValidSlug(slug))
                return BadRequest(new { success = false, message = "invalid_slug" });

            if (request == null || request.Items == null || request.Items.Count == 0)
                return BadRequest(new { success = false, message = "empty_cart" });

            if (string.IsNullOrWhiteSpace(request.RetailerName) ||
                string.IsNullOrWhiteSpace(request.Phone) ||
                string.IsNullOrWhiteSpace(request.ShopName) ||
                string.IsNullOrWhiteSpace(request.Area) ||
                string.IsNullOrWhiteSpace(request.Address))
            {
                return BadRequest(new { success = false, message = "missing_retailer_fields" });
            }

            var idempotencyKey = Request.Headers["X-Idempotency-Key"].FirstOrDefault()?.Trim();
            if (!string.IsNullOrWhiteSpace(idempotencyKey))
            {
                if (_idempotencyService.IsDuplicate($"catalog:{slug}:{idempotencyKey}", TimeSpan.FromMinutes(3)))
                    return Conflict(new { success = false, message = "duplicate_order_submission" });
            }

            var merchant = await _context.Merchants
                .FirstOrDefaultAsync(m =>
                    m.IsActive &&
                    m.IsCatalogActive &&
                    m.CatalogSlug.ToLower() == slug);
            if (merchant == null)
                return NotFound(new { success = false, message = "merchant_not_found" });

            var productIds = request.Items.Select(i => i.ProductId).ToList();
            var products = await _context.Products
                .Where(p => p.MerchantId == merchant.Id && p.IsActive && productIds.Contains(p.Id))
                .ToListAsync();

            if (products.Count != productIds.Count)
                return BadRequest(new { success = false, message = "some_products_unavailable" });

            foreach (var item in request.Items)
            {
                var product = products.First(p => p.Id == item.ProductId);
                if (item.Quantity <= 0)
                    return BadRequest(new { success = false, message = $"invalid_quantity:{product.NameAr}" });
                if (item.Quantity < product.MinOrderQuantity)
                    return BadRequest(new { success = false, message = $"min_quantity_not_met:{product.NameAr}" });
                if (product.StockQuantity < item.Quantity)
                    return BadRequest(new { success = false, message = $"out_of_stock:{product.NameAr}" });
            }

            var phone = request.Phone.Trim();
            if (phone.Length < 8 || phone.Length > 20)
                return BadRequest(new { success = false, message = "invalid_phone" });
            var retailer = await _context.Retailers.FirstOrDefaultAsync(r => r.PhoneNumber == phone);
            if (retailer == null)
            {
                retailer = new Retailer
                {
                    FullName = request.RetailerName.Trim(),
                    StoreName = request.ShopName.Trim(),
                    PhoneNumber = phone,
                    Address = request.Address.Trim(),
                    City = request.Area.Trim(),
                    VerificationStatus = VerificationStatus.Unverified,
                    IsVerified = false,
                    IsActive = true
                };
                _context.Retailers.Add(retailer);
            }

            decimal totalIQD = 0m;
            var order = new Order
            {
                MerchantId = merchant.Id,
                RetailerId = retailer.Id,
                OrderDate = DateTime.UtcNow,
                Status = OrderStatus.Pending,
                PaymentMethod = PaymentMethod.COD,
                PaymentStatus = PaymentStatus.Pending,
                ExchangeRateAtCheckout = 1310m,
                DeliveryAddress = request.Address.Trim(),
                Notes = request.Notes?.Trim() ?? "",
                Source = OrderSource.PrivateLink,
                GuestRetailerName = request.RetailerName.Trim(),
                GuestRetailerPhone = phone,
                GuestShopName = request.ShopName.Trim(),
                GuestArea = request.Area.Trim(),
                OrderNumber = GenerateOrderNumber()
            };

            foreach (var item in request.Items)
            {
                var product = products.First(p => p.Id == item.ProductId);
                var unitPriceIQD = product.BasePriceIQD > 0 ? product.BasePriceIQD : product.BasePriceUSD * 1310m;
                var subtotal = unitPriceIQD * item.Quantity;
                totalIQD += subtotal;
                order.OrderItems.Add(new OrderItem
                {
                    ProductId = product.Id,
                    ProductName = product.NameAr,
                    Unit = product.Unit,
                    Quantity = item.Quantity,
                    RequestedQuantity = item.Quantity,
                    FulfilledQuantity = item.Quantity,
                    UnitPriceIQD = unitPriceIQD,
                    SubtotalIQD = subtotal,
                    LockedPriceUSD = unitPriceIQD / 1310m
                });
                product.StockQuantity = Math.Max(0, product.StockQuantity - item.Quantity);
            }

            order.TotalAmountIQD = totalIQD;
            order.FinalTotalIQD = totalIQD;
            if (totalIQD < merchant.MinimumOrderValueIQD)
            {
                return BadRequest(new
                {
                    success = false,
                    message = "minimum_order_not_met",
                    minimumIQD = merchant.MinimumOrderValueIQD,
                    currentTotalIQD = totalIQD
                });
            }

            _context.Orders.Add(order);
            _context.Notifications.Add(new Notification
            {
                UserId = merchant.Id,
                Title = "طلب جديد (رابط خاص)",
                Body = $"طلب جديد بقيمة {totalIQD:N0} د.ع",
                Type = NotificationType.NewOrder,
                RelatedEntityId = order.Id.ToString(),
                RelatedEntityType = "Order"
            });
            await _context.SaveChangesAsync();

            await _notificationService.SendNotificationAsync(
                merchant.Id,
                "طلب جديد (رابط خاص)",
                $"طلب جديد بقيمة {totalIQD:N0} د.ع",
                NotificationType.NewOrder,
                order.Id.ToString());

            return Ok(new
            {
                success = true,
                data = new
                {
                    orderId = order.Id,
                    orderNumber = order.OrderNumber,
                    status = order.Status.ToString(),
                    source = order.Source.ToString(),
                    totalIQD = order.FinalTotalIQD
                }
            });
        }

        [HttpGet("orders/{orderNumber}")]
        public async Task<IActionResult> GetCatalogOrderStatus(string orderNumber, [FromQuery] string? phone = null)
        {
            if (!IsPrivateCatalogEnabled())
                return NotFound(new { success = false, message = "private_catalog_disabled" });
            if (string.IsNullOrWhiteSpace(orderNumber))
                return BadRequest(new { success = false, message = "invalid_order_number" });
            if (string.IsNullOrWhiteSpace(phone))
                return BadRequest(new { success = false, message = "phone_required" });

            var normalizedOrder = orderNumber.Trim().ToUpperInvariant();
            var normalizedPhone = NormalizePhone(phone);

            var order = await _context.Orders
                .Include(o => o.Merchant)
                .FirstOrDefaultAsync(o =>
                    o.OrderNumber == normalizedOrder &&
                    o.Source == OrderSource.PrivateLink);

            if (order == null)
                return NotFound(new { success = false, message = "order_not_found" });

            var phoneOk = string.Equals(order.GuestRetailerPhone?.Trim(), normalizedPhone, StringComparison.OrdinalIgnoreCase)
                || await _context.Retailers.AnyAsync(r => r.Id == order.RetailerId && r.PhoneNumber == normalizedPhone);
            if (!phoneOk)
                return NotFound(new { success = false, message = "order_not_found" });

            return Ok(new
            {
                success = true,
                data = new
                {
                    orderNumber = order.OrderNumber,
                    status = MapPublicStatus(order.Status),
                    statusRaw = order.Status.ToString(),
                    totalIQD = order.FinalTotalIQD,
                    createdAt = order.CreatedAt,
                    merchantName = order.Merchant?.StoreName ?? "",
                    merchantWhatsApp = order.Merchant?.WhatsAppNumber ?? ""
                }
            });
        }

        [HttpPost("orders/{orderNumber}/claim")]
        [Authorize(Roles = "Retailer")]
        public async Task<IActionResult> ClaimCatalogOrder(string orderNumber)
        {
            if (string.IsNullOrWhiteSpace(orderNumber))
                return BadRequest(new { success = false, message = "invalid_order_number" });

            var userId = User.FindFirstValue("sub") ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (!Guid.TryParse(userId, out var retailerId) || retailerId == Guid.Empty)
                return Unauthorized(new { success = false, message = "unauthorized" });

            var retailer = await _context.Retailers.FirstOrDefaultAsync(r => r.Id == retailerId);
            if (retailer == null)
                return Unauthorized(new { success = false, message = "retailer_not_found" });

            var normalizedOrder = orderNumber.Trim().ToUpperInvariant();
            var order = await _context.Orders.FirstOrDefaultAsync(o =>
                o.OrderNumber == normalizedOrder &&
                o.Source == OrderSource.PrivateLink);

            if (order == null)
                return NotFound(new { success = false, message = "order_not_found" });

            var guestPhone = NormalizePhone(order.GuestRetailerPhone);
            var retailerPhone = NormalizePhone(retailer.PhoneNumber);
            if (string.IsNullOrWhiteSpace(guestPhone) || !string.Equals(guestPhone, retailerPhone, StringComparison.Ordinal))
                return Forbid();

            order.RetailerId = retailerId;
            if (string.IsNullOrWhiteSpace(retailer.FullName) && !string.IsNullOrWhiteSpace(order.GuestRetailerName))
                retailer.FullName = order.GuestRetailerName.Trim();
            if (string.IsNullOrWhiteSpace(retailer.StoreName) && !string.IsNullOrWhiteSpace(order.GuestShopName))
                retailer.StoreName = order.GuestShopName.Trim();
            if (string.IsNullOrWhiteSpace(retailer.City) && !string.IsNullOrWhiteSpace(order.GuestArea))
                retailer.City = order.GuestArea.Trim();
            if (string.IsNullOrWhiteSpace(retailer.Address) && !string.IsNullOrWhiteSpace(order.DeliveryAddress))
                retailer.Address = order.DeliveryAddress.Trim();

            await _context.SaveChangesAsync();
            return Ok(new { success = true, data = new { orderId = order.Id, orderNumber = order.OrderNumber } });
        }

        private bool IsPrivateCatalogEnabled() =>
            _configuration.GetValue<bool>("Features:PrivateCatalogEnabled");

        private static string NormalizeSlug(string raw) => raw.Trim().ToLowerInvariant();
        private static bool IsValidSlug(string slug) =>
            slug.Length >= 3 && slug.Length <= 50 && CatalogSlugRegex.IsMatch(slug);

        private static string GenerateOrderNumber()
        {
            var datePart = DateTime.UtcNow.ToString("yyyyMMdd");
            var token = Guid.NewGuid().ToString("N")[..8].ToUpperInvariant();
            return $"KRM-{datePart}-{token}";
        }

        private static string MapPublicStatus(OrderStatus status) => status switch
        {
            OrderStatus.Pending => "pending",
            OrderStatus.Accepted => "confirmed",
            OrderStatus.Preparing => "preparing",
            OrderStatus.OutForDelivery => "out_for_delivery",
            OrderStatus.Delivered => "delivered",
            OrderStatus.Cancelled => "cancelled",
            _ => "pending"
        };

        private static string NormalizePhone(string raw)
        {
            var normalized = raw.Trim();
            var digits = new string(normalized.Where(char.IsDigit).ToArray());
            if (digits.StartsWith("00964")) digits = digits[5..];
            else if (digits.StartsWith("964")) digits = digits[3..];
            if (digits.StartsWith("0")) return digits;
            if (digits.StartsWith("7")) return $"0{digits}";
            return digits;
        }
    }

    public class CatalogOrderSubmitDto
    {
        public string RetailerName { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string ShopName { get; set; } = string.Empty;
        public string Area { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string? Notes { get; set; }
        public List<CatalogOrderItemDto> Items { get; set; } = new();
    }

    public class CatalogOrderItemDto
    {
        public Guid ProductId { get; set; }
        public int Quantity { get; set; }
    }
}
