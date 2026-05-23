using System.Collections.Concurrent;
using System.Threading;

namespace Karum.Api.Services
{
    public class RealtimeMetricsService
    {
        private long _activeConnections = 0;
        private long _totalConnections = 0;
        private long _totalDisconnections = 0;
        private long _totalEventsPublished = 0;
        private readonly ConcurrentDictionary<string, long> _eventsByType = new();

        public void Connected()
        {
            Interlocked.Increment(ref _activeConnections);
            Interlocked.Increment(ref _totalConnections);
        }

        public void Disconnected()
        {
            Interlocked.Decrement(ref _activeConnections);
            Interlocked.Increment(ref _totalDisconnections);
        }

        public void EventPublished(string eventType)
        {
            Interlocked.Increment(ref _totalEventsPublished);
            _eventsByType.AddOrUpdate(eventType, 1, (_, v) => v + 1);
        }

        public object Snapshot() => new
        {
            activeConnections = Interlocked.Read(ref _activeConnections),
            totalConnections = Interlocked.Read(ref _totalConnections),
            totalDisconnections = Interlocked.Read(ref _totalDisconnections),
            totalEventsPublished = Interlocked.Read(ref _totalEventsPublished),
            eventsByType = _eventsByType.ToDictionary(kv => kv.Key, kv => kv.Value)
        };
    }
}

