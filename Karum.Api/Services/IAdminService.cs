using System;
using System.Threading.Tasks;

namespace Karum.Api.Services
{
    public interface IAdminService
    {
        Task UpdateExchangeRateAsync(decimal newRate);
        Task ToggleUserVerificationAsync(Guid userId, bool isVerified);
    }
}
