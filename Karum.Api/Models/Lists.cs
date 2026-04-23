using System;
using System.Collections.Generic;

namespace Karum.Api.Models
{
    public class Favorite
    {
        public int Id { get; set; }
        public Guid RetailerId { get; set; }
        public Guid ProductId { get; set; }
        public DateTime AddedAt { get; set; } = DateTime.UtcNow;

        public Retailer? Retailer { get; set; }
        public Product? Product { get; set; }
    }

    public class SavedList
    {
        public int Id { get; set; }
        public Guid RetailerId { get; set; }
        
        public string NameAr { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public Retailer? Retailer { get; set; }
        public ICollection<SavedListItem> Items { get; set; } = new List<SavedListItem>();
    }

    public class SavedListItem
    {
        public int Id { get; set; }
        public int SavedListId { get; set; }
        public Guid ProductId { get; set; }
        
        public int DefaultQuantity { get; set; } = 1;

        public SavedList? SavedList { get; set; }
        public Product? Product { get; set; }
    }
}
