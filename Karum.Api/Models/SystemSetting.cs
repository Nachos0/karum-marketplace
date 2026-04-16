using System;

namespace Karum.Api.Models
{
    public class SystemSetting
    {
        public int Id { get; set; }
        public decimal CurrentExchangeRate { get; set; }
        public DateTime LastUpdated { get; set; } = DateTime.UtcNow;
    }
}
