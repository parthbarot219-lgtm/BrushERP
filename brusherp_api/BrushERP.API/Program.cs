
using System.Text;
using BrushERP.API.Configurations;
using BrushERP.API.Helpers;
using BrushERP.API.Security;
using BrushERP.DataAccess.Utility;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

// Allow uploads up to 100 MB
builder.WebHost.ConfigureKestrel(options =>
{
    options.Limits.MaxRequestBodySize = 100 * 1024 * 1024;
});

// Database
DBConnection.Initialize(builder.Configuration);

// Controllers and permissions
builder.Services.AddControllers(options =>
{
    options.Filters.Add<ModulePermissionFilter>();
});

builder.Services.AddScoped<ModulePermissionFilter>();
builder.Services.AddHttpContextAccessor();

// Repositories
builder.Services.AddRepositories();

// Swagger
builder.Services.AddEndpointsApiExplorer();

builder.Services.AddSwaggerGen(options =>
{
    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header
    });

    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

// CORS
builder.Services.AddCors(options =>
{
    options.AddPolicy("CorsPolicy", policy =>
    {
        var origins = builder.Configuration
            .GetSection("Cors:AllowedOrigins")
            .Get<string[]>() ?? ["http://localhost:4200"];

        policy.WithOrigins(origins)
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});

// JWT Authentication
var secret = builder.Configuration["Authentication:SecretKey"];

if (string.IsNullOrWhiteSpace(secret) ||
    Encoding.UTF8.GetByteCount(secret) < 32)
{
    throw new InvalidOperationException(
        "Authentication:SecretKey must contain at least 32 bytes.");
}

var issuer = builder.Configuration["Authentication:Issuer"] ?? "BrushERP";
var audience = builder.Configuration["Authentication:Audience"] ?? "BrushERP.Web";

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = issuer,

            ValidateAudience = true,
            ValidAudience = audience,

            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(secret)),

            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30)
        };
    });

builder.Services.AddAuthorization();

var app = builder.Build();

// Middleware
app.UseMiddleware<GlobalExceptionMiddleware>();

app.UseHttpsRedirection();
app.UseDefaultFiles();
app.UseStaticFiles();

app.UseRouting();

app.UseCors("CorsPolicy");

app.UseAuthentication();
app.UseAuthorization();

// Serve Angular static files


// Swagger only in development
//if (app.Environment.IsDevelopment())
//{
    app.UseSwagger();
    app.UseSwaggerUI();
//}

// API endpoints
app.MapControllers();

// Angular SPA fallback
app.MapFallbackToFile("index.html");

app.Run();
