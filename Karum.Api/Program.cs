using Karum.Api.Data;
using Karum.Api.Hubs;
using Karum.Api.Middleware;
using Karum.Api.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using System.Text;
using System.Threading.RateLimiting;
using Microsoft.Extensions.Logging;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase;
        options.JsonSerializerOptions.ReferenceHandler = System.Text.Json.Serialization.ReferenceHandler.IgnoreCycles;
        options.JsonSerializerOptions.Converters.Add(new System.Text.Json.Serialization.JsonStringEnumConverter());
    });
builder.Services.AddScoped<IMerchantService, MerchantService>();
builder.Services.AddScoped<IErrorLogService, ErrorLogService>();
builder.Services.AddScoped<INotificationDeliveryService, NotificationDeliveryService>();
builder.Services.AddSingleton<RealtimeMetricsService>();
builder.Services.AddSingleton<IdempotencyService>();
builder.Services.AddMemoryCache();
builder.Services.AddHostedService<CreditMonitoringService>();
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;

    options.AddPolicy("support-ticket-create", httpContext =>
    {
        var userKey = httpContext.User.FindFirst("sub")?.Value ?? httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"support-ticket-create:{userKey}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 5,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });

    options.AddPolicy("support-message-send", httpContext =>
    {
        var userKey = httpContext.User.FindFirst("sub")?.Value ?? httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"support-message-send:{userKey}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 20,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });

    options.AddPolicy("admin-support-message-send", httpContext =>
    {
        var userKey = httpContext.User.FindFirst("sub")?.Value ?? httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"admin-support-message-send:{userKey}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 40,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });

    options.AddPolicy("catalog-order-submit", httpContext =>
    {
        var ip = httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        var slug = httpContext.Request.RouteValues.TryGetValue("merchantSlug", out var value)
            ? value?.ToString() ?? "unknown"
            : "unknown";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"catalog-order-submit:{slug}:{ip}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 12,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });

    options.AddPolicy("auth-send-otp", httpContext =>
    {
        var ip = httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"auth-send-otp:{ip}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 8,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });

    options.AddPolicy("auth-verify-otp", httpContext =>
    {
        var ip = httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: $"auth-verify-otp:{ip}",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 20,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = QueueProcessingOrder.OldestFirst
            });
    });
});
builder.Services.AddOpenApi();
var configuredOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? Array.Empty<string>();
builder.Services.AddCors(options =>
{
    options.AddPolicy("karum", policy =>
    {
        if (configuredOrigins.Length > 0)
        {
            policy.WithOrigins(configuredOrigins).AllowAnyHeader().AllowAnyMethod();
        }
        else if (builder.Environment.IsDevelopment())
        {
            policy
                .WithOrigins("http://localhost:5173", "http://localhost:5174", "http://localhost:5175", "http://127.0.0.1:5173", "http://127.0.0.1:5174", "http://127.0.0.1:5175")
                .AllowAnyHeader()
                .AllowAnyMethod();
        }
        else
        {
            throw new InvalidOperationException("CORS origins missing. Configure Cors:AllowedOrigins in production.");
        }
    });
});
var redisConn = builder.Configuration.GetConnectionString("Redis");
if (!string.IsNullOrWhiteSpace(redisConn))
{
    builder.Services.AddSignalR().AddStackExchangeRedis(redisConn);
}
else
{
    builder.Services.AddSignalR();
}

var defaultConnection = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? Environment.GetEnvironmentVariable("CONNECTIONSTRINGS__DEFAULTCONNECTION");
if (string.IsNullOrWhiteSpace(defaultConnection))
{
    throw new InvalidOperationException("DefaultConnection is missing. Set ConnectionStrings:DefaultConnection.");
}
if (builder.Environment.IsProduction())
{
    var lowered = defaultConnection.ToLowerInvariant();
    if (lowered.Contains("localhost") || lowered.Contains("127.0.0.1"))
    {
        throw new InvalidOperationException(
            "Invalid production database configuration: localhost/127.0.0.1 is not allowed for ConnectionStrings:DefaultConnection.");
    }
}
builder.Services.AddDbContext<KarumDbContext>(options =>
    options.UseNpgsql(defaultConnection));

var jwtSecret = builder.Configuration["Jwt:Secret"] ?? Environment.GetEnvironmentVariable("JWT_SECRET");
if (string.IsNullOrWhiteSpace(jwtSecret))
{
    throw new InvalidOperationException("JWT secret is missing. Set Jwt:Secret or JWT_SECRET.");
}
if (builder.Environment.IsProduction() && jwtSecret == "karum-local-dev-jwt-secret-2026-basra-wholesale-32bytes-min")
{
    throw new InvalidOperationException("Invalid production JWT secret. Configure a real secret via Jwt:Secret or JWT_SECRET.");
}
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.MapInboundClaims = false;
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var accessToken = context.Request.Query["access_token"];
                var path = context.HttpContext.Request.Path;
                if (!string.IsNullOrEmpty(accessToken) && path.StartsWithSegments("/hubs/realtime"))
                    context.Token = accessToken;
                return Task.CompletedTask;
            }
        };
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = "karum.iq",
            ValidAudience = "karum-mobile",
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecret)),
            NameClaimType = "sub",
            RoleClaimType = "role"
        };
    });

var app = builder.Build();

app.UseMiddleware<ErrorLoggingMiddleware>();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

var disableHttpsRedirect = string.Equals(
    Environment.GetEnvironmentVariable("DISABLE_HTTPS_REDIRECT"),
    "true",
    StringComparison.OrdinalIgnoreCase);
if (!disableHttpsRedirect)
{
    app.UseHttpsRedirection();
}

app.UseDefaultFiles();
app.UseStaticFiles();

app.UseCors("karum");

app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();

app.MapGet("/m/{slug}", (string slug, IWebHostEnvironment env) =>
{
    var filePath = Path.Combine(env.WebRootPath, "catalog-react", "index.html");
    if (!File.Exists(filePath))
        return Results.Problem("catalog_react_not_deployed", statusCode: StatusCodes.Status503ServiceUnavailable);
    return Results.File(filePath, "text/html; charset=utf-8");
});

app.MapGet("/order/{slug}", (string slug, IWebHostEnvironment env) =>
{
    var filePath = Path.Combine(env.WebRootPath, "catalog-react", "index.html");
    if (!File.Exists(filePath))
        return Results.Problem("catalog_react_not_deployed", statusCode: StatusCodes.Status503ServiceUnavailable);
    return Results.File(filePath, "text/html; charset=utf-8");
});

app.MapControllers();
app.MapHub<RealtimeHub>("/hubs/realtime");

using (var scope = app.Services.CreateScope())
{
    var logger = scope.ServiceProvider.GetRequiredService<ILoggerFactory>().CreateLogger("Startup");
    try
    {
        var db = scope.ServiceProvider.GetRequiredService<KarumDbContext>();
        db.Database.Migrate();
        db.Database.ExecuteSqlRaw(@"
CREATE TABLE IF NOT EXISTS ""RetailerAddresses"" (
  ""Id"" uuid PRIMARY KEY,
  ""RetailerId"" uuid NOT NULL REFERENCES ""Users""(""Id"") ON DELETE CASCADE,
  ""Label"" text NOT NULL DEFAULT '',
  ""City"" text NOT NULL DEFAULT '',
  ""AddressLine"" text NOT NULL DEFAULT '',
  ""ContactPhone"" text NOT NULL DEFAULT '',
  ""IsDefault"" boolean NOT NULL DEFAULT false,
  ""CreatedAt"" timestamp with time zone NOT NULL DEFAULT now(),
  ""UpdatedAt"" timestamp with time zone NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ""IX_RetailerAddresses_RetailerId_IsDefault"" ON ""RetailerAddresses"" (""RetailerId"", ""IsDefault"");

CREATE TABLE IF NOT EXISTS ""SupportTickets"" (
  ""Id"" uuid PRIMARY KEY,
  ""RetailerId"" uuid NOT NULL REFERENCES ""Users""(""Id"") ON DELETE CASCADE,
  ""OrderId"" uuid NULL REFERENCES ""Orders""(""Id"") ON DELETE SET NULL,
  ""OrderNumber"" text NULL,
  ""Subject"" text NOT NULL DEFAULT '',
  ""Category"" text NOT NULL DEFAULT '',
  ""Source"" text NOT NULL DEFAULT 'HelpCenter',
  ""Priority"" integer NOT NULL DEFAULT 1,
  ""Status"" integer NOT NULL DEFAULT 0,
  ""AssignedToAdminId"" uuid NULL REFERENCES ""Users""(""Id"") ON DELETE SET NULL,
  ""CreatedAt"" timestamp with time zone NOT NULL DEFAULT now(),
  ""UpdatedAt"" timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE ""SupportTickets"" ADD COLUMN IF NOT EXISTS ""OrderId"" uuid NULL;
ALTER TABLE ""SupportTickets"" ADD COLUMN IF NOT EXISTS ""OrderNumber"" text NULL;
ALTER TABLE ""SupportTickets"" ADD COLUMN IF NOT EXISTS ""Source"" text NOT NULL DEFAULT 'HelpCenter';
ALTER TABLE ""SupportTickets"" ADD COLUMN IF NOT EXISTS ""Priority"" integer NOT NULL DEFAULT 1;
ALTER TABLE ""SupportTickets"" ADD COLUMN IF NOT EXISTS ""AssignedToAdminId"" uuid NULL;
DO $$ BEGIN
  ALTER TABLE ""SupportTickets"" ADD CONSTRAINT ""FK_SupportTickets_Orders_OrderId"" FOREIGN KEY (""OrderId"") REFERENCES ""Orders""(""Id"") ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
DO $$ BEGIN
  ALTER TABLE ""SupportTickets"" ADD CONSTRAINT ""FK_SupportTickets_Users_AssignedToAdminId"" FOREIGN KEY (""AssignedToAdminId"") REFERENCES ""Users""(""Id"") ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
CREATE INDEX IF NOT EXISTS ""IX_SupportTickets_Status_AssignedToAdminId_UpdatedAt"" ON ""SupportTickets"" (""Status"", ""AssignedToAdminId"", ""UpdatedAt"");

CREATE TABLE IF NOT EXISTS ""SupportTicketMessages"" (
  ""Id"" uuid PRIMARY KEY,
  ""TicketId"" uuid NOT NULL REFERENCES ""SupportTickets""(""Id"") ON DELETE CASCADE,
  ""SenderUserId"" uuid NOT NULL REFERENCES ""Users""(""Id"") ON DELETE RESTRICT,
  ""IsFromSupportAgent"" boolean NOT NULL DEFAULT false,
  ""IsInternalNote"" boolean NOT NULL DEFAULT false,
  ""Message"" text NOT NULL DEFAULT '',
  ""CreatedAt"" timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE ""SupportTicketMessages"" ADD COLUMN IF NOT EXISTS ""IsInternalNote"" boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX IF NOT EXISTS ""UX_Orders_OrderNumber_NotEmpty""
ON ""Orders"" (""OrderNumber"")
WHERE ""OrderNumber"" IS NOT NULL AND ""OrderNumber"" <> '';");
        db.Database.ExecuteSqlRaw(@"
ALTER TABLE ""Users"" ADD COLUMN IF NOT EXISTS ""CatalogSlug"" text NOT NULL DEFAULT '';
ALTER TABLE ""Users"" ADD COLUMN IF NOT EXISTS ""CatalogMode"" integer NOT NULL DEFAULT 0;
ALTER TABLE ""Users"" ADD COLUMN IF NOT EXISTS ""IsCatalogActive"" boolean NOT NULL DEFAULT true;
CREATE UNIQUE INDEX IF NOT EXISTS ""IX_Users_CatalogSlug_NotEmpty""
ON ""Users"" (""CatalogSlug"")
WHERE ""Role"" = 1 AND ""CatalogSlug"" IS NOT NULL AND ""CatalogSlug"" <> '';

ALTER TABLE ""Orders"" ADD COLUMN IF NOT EXISTS ""Source"" integer NOT NULL DEFAULT 0;
ALTER TABLE ""Orders"" ADD COLUMN IF NOT EXISTS ""GuestRetailerName"" text NOT NULL DEFAULT '';
ALTER TABLE ""Orders"" ADD COLUMN IF NOT EXISTS ""GuestRetailerPhone"" text NOT NULL DEFAULT '';
ALTER TABLE ""Orders"" ADD COLUMN IF NOT EXISTS ""GuestShopName"" text NOT NULL DEFAULT '';
ALTER TABLE ""Orders"" ADD COLUMN IF NOT EXISTS ""GuestArea"" text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS ""IX_Orders_MerchantId_Source_CreatedAt""
ON ""Orders"" (""MerchantId"", ""Source"", ""CreatedAt"");
");
        db.Database.ExecuteSqlRaw(@"
CREATE TABLE IF NOT EXISTS ""SupportMacros"" (
  ""Id"" uuid PRIMARY KEY,
  ""Title"" text NOT NULL DEFAULT '',
  ""Body"" text NOT NULL DEFAULT '',
  ""Category"" text NOT NULL DEFAULT 'General',
  ""IsActive"" boolean NOT NULL DEFAULT true,
  ""SortOrder"" integer NOT NULL DEFAULT 0,
  ""CreatedAt"" timestamp with time zone NOT NULL DEFAULT now(),
  ""UpdatedAt"" timestamp with time zone NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ""IX_SupportMacros_IsActive_SortOrder"" ON ""SupportMacros"" (""IsActive"", ""SortOrder"");
CREATE TABLE IF NOT EXISTS ""SupportActionLogs"" (
  ""Id"" integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  ""Timestamp"" timestamp with time zone NOT NULL DEFAULT now(),
  ""Action"" text NOT NULL DEFAULT '',
  ""EntityType"" text NOT NULL DEFAULT '',
  ""EntityId"" text NOT NULL DEFAULT '',
  ""Metadata"" text NULL,
  ""ActorUserId"" text NULL,
  ""ActorName"" text NULL
);
CREATE INDEX IF NOT EXISTS ""IX_SupportActionLogs_Timestamp_Action"" ON ""SupportActionLogs"" (""Timestamp"", ""Action"");
");
        db.Database.ExecuteSqlRaw(@"
UPDATE ""Users""
SET ""VerificationStatus"" = 2,
    ""IsVerified"" = TRUE
WHERE ""Role"" = 2;
");
        IraqLocationCatalog.SeedMissingAsync(db).GetAwaiter().GetResult();
    }
    catch (Exception ex)
    {
        if (app.Environment.IsDevelopment())
        {
            logger.LogWarning(ex, "Database startup migration skipped because the database is unreachable.");
        }
        else
        {
            throw;
        }
    }
}

app.Run();
