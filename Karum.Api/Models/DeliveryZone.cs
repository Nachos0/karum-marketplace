using System.ComponentModel.DataAnnotations;

namespace Karum.Api.Models
{
    public class DeliveryZone
    {
        public int Id { get; set; }
        
        [Required]
        public string CityName { get; set; } = string.Empty;
        
        [Required]
        public string NeighborhoodName { get; set; } = string.Empty;
        
        public bool IsActive { get; set; } = true;
    }
}
