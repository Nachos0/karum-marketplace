namespace Karum.Api.Models
{
    public class ErrorLog
    {
        public int Id { get; set; }
        public DateTime Timestamp { get; set; }
        public string Method { get; set; } = string.Empty;
        public string Endpoint { get; set; } = string.Empty;
        public string? RequestBody { get; set; }
        public string ExceptionMessage { get; set; } = string.Empty;
        public string ExceptionType { get; set; } = string.Empty;
        public string StackTrace { get; set; } = string.Empty;
        public string? InnerException { get; set; }
        public string? UserId { get; set; }
        public long DurationMs { get; set; }
    }
}
