using System;

namespace Karum.Api.Models
{
    public class Product
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid MerchantId { get; set; }
        public string Name { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string Category { get; set; } = "عام";
        public decimal BasePriceUSD { get; set; }
        public int StockQuantity { get; set; }
        public string ImageUrl { get; set; } = "";
        public bool IsActive { get; set; } = true;

        public Merchant? Merchant { get; set; }
    }
}
