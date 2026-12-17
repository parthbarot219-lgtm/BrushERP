using System.Diagnostics;
using System.Net;
using System.Text.Json;
using Microsoft.Data.SqlClient;

namespace BrushERP.API.Helpers;

public sealed class GlobalExceptionMiddleware(RequestDelegate next, ILogger<GlobalExceptionMiddleware> logger)
{
    public async Task InvokeAsync(HttpContext context)
    {
        var stopwatch = Stopwatch.StartNew();
        var correlationId = context.Request.Headers["X-Correlation-ID"].FirstOrDefault();
        if (string.IsNullOrWhiteSpace(correlationId)) correlationId = context.TraceIdentifier;
        context.Response.Headers["X-Correlation-ID"] = correlationId;

        try
        {
            await next(context);
            logger.LogInformation("HTTP {Method} {Path} responded {StatusCode} in {ElapsedMs} ms with correlation ID {CorrelationId}",
                context.Request.Method, context.Request.Path, context.Response.StatusCode, stopwatch.ElapsedMilliseconds, correlationId);
        }
        catch (Exception exception)
        {
            stopwatch.Stop();
            var isTransientDatabaseError = exception is SqlException { IsTransient: true };
            var statusCode = isTransientDatabaseError ? (int)HttpStatusCode.ServiceUnavailable : (int)HttpStatusCode.InternalServerError;
            logger.LogError(exception, "Unhandled {ExceptionType} for HTTP {Method} {Path}; status {StatusCode}; duration {ElapsedMs} ms; correlation ID {CorrelationId}",
                exception.GetType().Name, context.Request.Method, context.Request.Path, statusCode, stopwatch.ElapsedMilliseconds, correlationId);
            if (context.Response.HasStarted) throw;

            context.Response.Clear();
            context.Response.StatusCode = statusCode;
            context.Response.ContentType = "application/json";
            await context.Response.WriteAsync(JsonSerializer.Serialize(new
            {
                message = isTransientDatabaseError ? "The database is temporarily unavailable." : "The request could not be completed.",
                correlationId,
                status = statusCode, data = (object?)null, totalPage = 0, pageSize = 10, pageNumber = 1,
                totalRecord = 0, returnId = (long?)null, errorCode = statusCode
            }));
        }
    }
}
