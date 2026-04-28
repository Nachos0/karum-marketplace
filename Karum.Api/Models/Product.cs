using System;
using System.Collections.Generic;
using System.Text.Json.Serialization;

namespace Karum.Api.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))]
    public enum ProductUnit
    {
        Piece,     // حبة
        Carton,    // كرتون
        Kilogram,  // كيلو
        Dozen,     // دزينة
        Box        // صندوق
    }

    public class Product
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid MerchantId { get; set; }
        
        public string NameAr { get; set; } = string.Empty;
        public string NameEn { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        
        public decimal BasePriceUSD { get; set; }
        public decimal BasePriceIQD { get; set; }
        
        public ProductUnit Unit { get; set; } = ProductUnit.Piece;
        
        public string Category { get; set; } = "عام";
        public string SubCategory { get; set; } = string.Empty;
        
        public int StockQuantity { get; set; } = 0;
        public int MinOrderQuantity { get; set; } = 1;
        public int ReorderPoint { get; set; } = 5;
        
        public decimal AverageDailySales { get; set; } = 0m;
        
        public string ImageUrl { get; set; } = string.Empty;
        
        public bool IsActive { get; set; } = true;
        public bool IsFeatured { get; set; } = false;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

        public Merchant? Merchant { get; set; }
        
        // Tier pricing
        public ICollection<ProductPriceTier> PriceTiers { get; set; } = new List<ProductPriceTier>();
    }
}
