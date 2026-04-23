using System;

namespace Karum.Api.Models
{
    public class ExchangeRate
    {
        public int Id { get; set; }
        
        public decimal USDtoIQD { get; set; }
        public Guid SetByAdminId { get; set; }
        
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public SuperAdmin? SetByAdmin { get; set; }
    }
}
