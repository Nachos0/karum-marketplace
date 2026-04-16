using System;

namespace Karum.Api.DTOs
{
    public class UpdateExchangeRateDto
    {
        public decimal NewExchangeRate { get; set; }
    }

    public class VerifyUserDto
    {
        public Guid UserId { get; set; }
        public bool IsVerified { get; set; }
    }
}
