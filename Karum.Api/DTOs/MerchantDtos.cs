using System;

namespace Karum.Api.DTOs
{
    public class CreateProductDto
    {
        public Guid MerchantId { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public decimal BasePriceUSD { get; set; }
        public int StockQuantity { get; set; }
        public string? ImageUrl { get; set; }
    }

    public class UpdateQuantityDto
    {
        public Guid OrderItemId { get; set; }
        public int NewQuantity { get; set; }
    }
}
