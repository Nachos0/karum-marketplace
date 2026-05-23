using Microsoft.Extensions.Caching.Memory;

namespace Karum.Api.Services
{
    public class IdempotencyService
    {
        private readonly IMemoryCache _cache;

        public IdempotencyService(IMemoryCache cache)
        {
            _cache = cache;
        }

        public bool IsDuplicate(string scope, TimeSpan ttl)
        {
            if (_cache.TryGetValue(scope, out _))
                return true;

            _cache.Set(scope, true, ttl);
            return false;
        }
    }
}
