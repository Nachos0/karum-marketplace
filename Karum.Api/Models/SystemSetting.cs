using System;

namespace Karum.Api.Models
{
    public class SystemSetting
    {
        public int Id { get; set; }
        public decimal CurrentExchangeRate { get; set; }
        public DateTime LastUpdated { get; set; } = DateTime.UtcNow;
        public decimal CommissionRate { get; set; } = 0.02m;
        public decimal MinOrderIQD { get; set; } = 50000m;
        public bool MaintenanceMode { get; set; } = false;
    }
}
