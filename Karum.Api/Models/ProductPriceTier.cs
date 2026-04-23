using System;

namespace Karum.Api.Models
{
    public class ProductPriceTier
    {
        public int Id { get; set; }
        public Guid ProductId { get; set; }
        
        public int MinQuantity { get; set; }
        public decimal PriceIQD { get; set; }

        public Product? Product { get; set; }
    }
}
