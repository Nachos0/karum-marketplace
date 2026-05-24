using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Karum.Api.Data;
using Karum.Api.Models;
using Karum.Api.Services;
using System;
using System.Diagnostics;
using ClosedXML.Excel;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = "SuperAdmin")]
    public class MerchantController : ControllerBase
    {
        private readonly KarumDbContext _context;
        private readonly INotificationDeliveryService _notificationService;

        public MerchantController(KarumDbContext context, INotificationDeliveryService notificationService)
        {
            _context = context;
            _notificationService = notificationService;
        }

        [HttpGet("{merchantId}/orders")]
        public async Task<IActionResult> GetPendingOrders(Guid merchantId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var orders = await _context.Orders
                    .Include(o => o.OrderItems)
                    .ThenInclude(oi => oi.Product)
                    .Where(o => o.MerchantId == merchantId && o.Status == OrderStatus.Pending)
                    .ToListAsync();

                return Ok(orders);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpGet("all/orders")]
        public async Task<IActionResult> GetAllPendingOrders()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var orders = await _context.Orders
                    .Include(o => o.OrderItems)
                    .ThenInclude(oi => oi.Product)
                    .Where(o => o.Status == OrderStatus.Pending)
                    .ToListAsync();

                return Ok(orders);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        public class OrderItemUpdateDto
        {
            public Guid OrderItemId { get; set; }
            public int NewQuantity { get; set; }
        }

        [HttpPut("order/{orderId}/update")]
        public async Task<IActionResult> UpdateOrderPartialFulfillment(Guid orderId, [FromBody] List<OrderItemUpdateDto> updates)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var order = await _context.Orders
                    .Include(o => o.OrderItems)
                    .FirstOrDefaultAsync(o => o.Id == orderId);

                if (order == null || order.Status != OrderStatus.Pending)
                    return NotFound("Order not found or not pending.");

                foreach (var update in updates)
                {
                    var item = order.OrderItems.FirstOrDefault(i => i.Id == update.OrderItemId);
                    if (item != null)
                        item.FulfilledQuantity = update.NewQuantity;
                }

                decimal newTotalUsd = 0;
                foreach (var item in order.OrderItems)
                    newTotalUsd += item.LockedPriceUSD * item.FulfilledQuantity;

                order.FinalTotalIQD = newTotalUsd * order.ExchangeRateAtCheckout;

                await _context.SaveChangesAsync();

                return Ok(order);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("order/{orderId}/accept")]
        public async Task<IActionResult> AcceptOrder(Guid orderId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var order = await _context.Orders
                    .Include(o => o.OrderItems)
                    .ThenInclude(oi => oi.Product)
                    .FirstOrDefaultAsync(o => o.Id == orderId);

                if (order == null) return NotFound("Order not found.");

                order.Status = OrderStatus.Preparing;

                foreach (var item in order.OrderItems)
                {
                    if (item.Product != null && item.FulfilledQuantity > 0)
                        item.Product.StockQuantity = Math.Max(0, item.Product.StockQuantity - item.FulfilledQuantity);
                }

                await _context.SaveChangesAsync();

                await _notificationService.SendNotificationAsync(
                    order.RetailerId,
                    "الطلب قيد التجهيز",
                    $"التاجر وافق على طلبك رقم #{order.Id.ToString().Substring(0, 6)} وبدأ بتجهيزه.",
                    NotificationType.StatusUpdate,
                    order.Id.ToString()
                );

                return Ok(order);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        public class OrderStatusUpdateDto
        {
            public string Status { get; set; } = string.Empty;
        }

        [HttpPut("order/{orderId}/status")]
        public async Task<IActionResult> UpdateOrderStatus(Guid orderId, [FromBody] OrderStatusUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var order = await _context.Orders.FindAsync(orderId);
                if (order == null) return NotFound("Order not found.");

                if (!Enum.TryParse<OrderStatus>(request.Status, true, out var newStatus))
                    return BadRequest($"Invalid status: {request.Status}. Valid values: Pending, Processing, Delivered, Cancelled");

                order.Status = newStatus;
                await _context.SaveChangesAsync();

                string statusStr = newStatus switch
                {
                    OrderStatus.Delivered => "مكتمل",
                    OrderStatus.Cancelled => "ملغي",
                    OrderStatus.Pending => "معلق",
                    OrderStatus.Preparing => "قيد التجهيز",
                    OrderStatus.OutForDelivery => "في الطريق إليك",
                    _ => "تم تحديث الطلب"
                };

                await _notificationService.SendNotificationAsync(
                    order.RetailerId,
                    "تم تحديث حالة الطلب",
                    $"حالة طلبك رقم #{order.Id.ToString().Substring(0, 6)} أصبحت: {statusStr}",
                    NotificationType.StatusUpdate,
                    order.Id.ToString()
                );

                return Ok(new { order.Id, Status = order.Status.ToString() });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        public class ProductCreateDto
        {
            public string NameAr { get; set; } = string.Empty;
            public decimal BasePriceUSD { get; set; }
            public string Category { get; set; } = "عام";
            public string ImageUrl { get; set; } = string.Empty;
        }

        [HttpGet("/api/merchant/{merchantId}/products")]
        public async Task<IActionResult> GetProducts(string merchantId)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var mId = Guid.TryParse(merchantId, out var parsed) ? parsed : Guid.Empty;
                if (mId == Guid.Empty)
                {
                    var firstMerchant = await _context.Merchants.FirstOrDefaultAsync();
                    if (firstMerchant != null) mId = firstMerchant.Id;
                }

                var products = await _context.Products.Where(p => p.MerchantId == mId && p.IsActive).ToListAsync();
                return Ok(products);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("/api/merchant/{merchantId}/products")]
        public async Task<IActionResult> CreateProduct(string merchantId, [FromBody] ProductCreateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (request == null) return BadRequest("Invalid Data");

                var mId = Guid.TryParse(merchantId, out var parsed) ? parsed : Guid.Empty;
                if (mId == Guid.Empty)
                {
                    var firstMerchant = await _context.Merchants.FirstOrDefaultAsync();
                    if (firstMerchant != null) mId = firstMerchant.Id;
                }

                var product = new Product
                {
                    Id = Guid.NewGuid(),
                    NameAr = request.NameAr,
                    BasePriceUSD = request.BasePriceUSD,
                    Category = request.Category,
                    ImageUrl = request.ImageUrl,
                    MerchantId = mId
                };
                _context.Products.Add(product);
                await _context.SaveChangesAsync();
                return Ok(product);
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        public class StockUpdateDto { public int Quantity { get; set; } }

        [HttpPut("/api/merchant/{merchantId}/products/{productId}/stock")]
        public async Task<IActionResult> UpdateStock(string merchantId, string productId, [FromBody] StockUpdateDto request)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var pId = Guid.TryParse(productId, out var pp) ? pp : Guid.Empty;
                var product = await _context.Products.FindAsync(pId);
                if (product == null) return NotFound();
                product.StockQuantity = Math.Max(0, request.Quantity);
                await _context.SaveChangesAsync();
                return Ok(new { product.Id, product.StockQuantity });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }

        [HttpPost("/api/merchant/{merchantId}/products/upload")]
        public async Task<IActionResult> UploadProductsExcel(string merchantId, IFormFile file)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                if (file == null || !file.FileName.EndsWith(".xlsx"))
                    return BadRequest("Invalid Excel file.");

                var mId = Guid.TryParse(merchantId, out var parsed) ? parsed : Guid.Empty;
                if (mId == Guid.Empty)
                {
                    var firstMerchant = await _context.Merchants.FirstOrDefaultAsync();
                    if (firstMerchant != null) mId = firstMerchant.Id;
                }

                var products = new List<Product>();

                using (var stream = new MemoryStream())
                {
                    await file.CopyToAsync(stream);
                    using (var workbook = new XLWorkbook(stream))
                    {
                        var worksheet = workbook.Worksheets.First();
                        var rowCount = worksheet.RowsUsed().Count();

                        for (int row = 2; row <= rowCount; row++)
                        {
                            var name = worksheet.Cell(row, 1).GetString();
                            if (string.IsNullOrWhiteSpace(name)) continue;

                            decimal price = 0;
                            if (worksheet.Cell(row, 2).TryGetValue<decimal>(out var parsedPrice)) price = parsedPrice;

                            var category = worksheet.Cell(row, 3).GetString();
                            var imageUrl = worksheet.Cell(row, 4).GetString();

                            products.Add(new Product
                            {
                                Id = Guid.NewGuid(),
                                MerchantId = mId,
                                NameAr = name,
                                BasePriceUSD = price,
                                Category = string.IsNullOrWhiteSpace(category) ? "عام" : category,
                                ImageUrl = string.IsNullOrWhiteSpace(imageUrl) ? "" : imageUrl
                            });
                        }
                    }
                }

                await _context.Products.AddRangeAsync(products);
                await _context.SaveChangesAsync();

                return Ok(new { count = products.Count });
            }
            catch (Exception ex)
            {
                sw.Stop();
                var _errorLog = HttpContext.RequestServices.GetRequiredService<IErrorLogService>();
                await _errorLog.SaveErrorAsync(HttpContext, ex, sw.ElapsedMilliseconds);
                return StatusCode(500, new { success = false, message = ex.Message, type = ex.GetType().Name });
            }
        }
    }
}
