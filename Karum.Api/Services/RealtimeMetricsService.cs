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
        private long _reconnectSamples = 0;
        private double _reconnectLatencyTotalMs = 0;
        private readonly object _sync = new();
        private readonly ConcurrentDictionary<string, long> _eventsByType = new();
        private readonly ConcurrentDictionary<string, DateTime> _activeConnectionStartById = new();
        private readonly ConcurrentDictionary<string, DateTime> _lastDisconnectByUserId = new();
        private readonly ConcurrentQueue<DateTime> _recentDisconnections = new();

        public void Connected(string connectionId, string? userId)
        {
            Interlocked.Increment(ref _activeConnections);
            Interlocked.Increment(ref _totalConnections);
            _activeConnectionStartById[connectionId] = DateTime.UtcNow;

            if (!string.IsNullOrWhiteSpace(userId) && _lastDisconnectByUserId.TryRemove(userId, out var lastDownAt))
            {
                var latencyMs = Math.Max(0, (DateTime.UtcNow - lastDownAt).TotalMilliseconds);
                Interlocked.Increment(ref _reconnectSamples);
                lock (_sync)
                {
                    _reconnectLatencyTotalMs += latencyMs;
                }
            }
        }

        public void Disconnected(string connectionId, string? userId)
        {
            Interlocked.Decrement(ref _activeConnections);
            Interlocked.Increment(ref _totalDisconnections);
            _activeConnectionStartById.TryRemove(connectionId, out _);
            if (!string.IsNullOrWhiteSpace(userId))
                _lastDisconnectByUserId[userId] = DateTime.UtcNow;
            _recentDisconnections.Enqueue(DateTime.UtcNow);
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
            eventsByType = _eventsByType.ToDictionary(kv => kv.Key, kv => kv.Value),
            disconnectRatePerMinute = DisconnectRatePerMinute(),
            reconnectLatencyAvgMs = ReconnectLatencyAvgMs(),
            reconnectSamples = Interlocked.Read(ref _reconnectSamples)
        };

        private double DisconnectRatePerMinute()
        {
            var cutoff = DateTime.UtcNow.AddMinutes(-5);
            while (_recentDisconnections.TryPeek(out var ts) && ts < cutoff)
                _recentDisconnections.TryDequeue(out _);
            var count = _recentDisconnections.Count;
            return Math.Round(count / 5.0, 2);
        }

        private double ReconnectLatencyAvgMs()
        {
            var samples = Interlocked.Read(ref _reconnectSamples);
            if (samples <= 0) return 0;
            lock (_sync)
            {
                return Math.Round(_reconnectLatencyTotalMs / samples, 2);
            }
        }
    }
}
