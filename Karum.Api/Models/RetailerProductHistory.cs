using System;

namespace Karum.Api.Models
{
    public class RetailerProductHistory
    {
        public int Id { get; set; }

        public Guid RetailerId { get; set; }
        public Guid ProductId { get; set; }

        public DateTime LastOrderedDate { get; set; }
        public decimal AverageOrderIntervalDays { get; set; }
        public decimal AverageQuantity { get; set; }
        public int TotalOrderCount { get; set; }

        public Retailer? Retailer { get; set; }
        public Product? Product { get; set; }
    }
}
