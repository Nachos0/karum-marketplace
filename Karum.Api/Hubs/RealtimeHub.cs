using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using System;
using System.Security.Claims;
using Karum.Api.Services;

namespace Karum.Api.Hubs
{
    [Authorize]
    public class RealtimeHub : Hub
    {
        private readonly RealtimeMetricsService _metrics;
        public RealtimeHub(RealtimeMetricsService metrics) { _metrics = metrics; }

        public override async Task OnConnectedAsync()
        {
            var userId = Context.User?.FindFirstValue("sub") ?? Context.User?.FindFirstValue(ClaimTypes.NameIdentifier);
            _metrics.Connected(Context.ConnectionId, userId);
            if (!string.IsNullOrWhiteSpace(userId))
                await Groups.AddToGroupAsync(Context.ConnectionId, $"user:{userId}");
            var role = Context.User?.FindFirstValue("role");
            if (string.Equals(role, "SuperAdmin", StringComparison.OrdinalIgnoreCase))
                await Groups.AddToGroupAsync(Context.ConnectionId, "admin-support");

            await base.OnConnectedAsync();
        }

        public override async Task OnDisconnectedAsync(Exception? exception)
        {
            var userId = Context.User?.FindFirstValue("sub") ?? Context.User?.FindFirstValue(ClaimTypes.NameIdentifier);
            _metrics.Disconnected(Context.ConnectionId, userId);
            await base.OnDisconnectedAsync(exception);
        }

        public Task JoinTicket(string ticketId) => Groups.AddToGroupAsync(Context.ConnectionId, $"ticket:{ticketId}");
        public Task LeaveTicket(string ticketId) => Groups.RemoveFromGroupAsync(Context.ConnectionId, $"ticket:{ticketId}");
    }
}
