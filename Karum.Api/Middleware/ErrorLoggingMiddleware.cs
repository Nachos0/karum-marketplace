using Karum.Api.Services;
using System.Diagnostics;
using System.Text.Json;

namespace Karum.Api.Middleware
{
    public class ErrorLoggingMiddleware
    {
        private readonly RequestDelegate _next;

        public ErrorLoggingMiddleware(RequestDelegate next)
        {
            _next = next;
        }

        public async Task InvokeAsync(HttpContext context)
        {
            context.Request.EnableBuffering();

            var sw = Stopwatch.StartNew();
            try
            {
                await _next(context);
            }
            catch (Exception ex)
            {
                sw.Stop();

                Console.WriteLine($"[ERROR] {DateTime.UtcNow:u} {context.Request.Method} {context.Request.Path}");
                Console.WriteLine($"  Type:    {ex.GetType().Name}");
                Console.WriteLine($"  Message: {ex.Message}");
                Console.WriteLine($"  Duration: {sw.ElapsedMilliseconds}ms");
                Console.WriteLine($"  Stack:   {ex.StackTrace}");
                if (ex.InnerException != null)
                    Console.WriteLine($"  Inner:   {ex.InnerException.Message}");

                try
                {
                    var errorLogService = context.RequestServices.GetRequiredService<IErrorLogService>();
                    await errorLogService.SaveErrorAsync(context, ex, sw.ElapsedMilliseconds);
                }
                catch (Exception logEx)
                {
                    Console.WriteLine($"[ERROR LOGGER FAILED] {logEx.Message}");
                }

                context.Response.StatusCode = 500;
                context.Response.ContentType = "application/json";

                var response = new
                {
                    success = false,
                    error = new
                    {
                        type = ex.GetType().Name,
                        message = ex.Message,
                        inner = ex.InnerException?.Message,
                        stackTrace = ex.StackTrace,
                        durationMs = sw.ElapsedMilliseconds,
                        endpoint = context.Request.Path.ToString(),
                        method = context.Request.Method,
                        timestamp = DateTime.UtcNow
                    }
                };

                await context.Response.WriteAsync(JsonSerializer.Serialize(response));
            }
        }
    }
}
