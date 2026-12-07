using System.Net;
using System.Text.Json;

namespace BrushERP.API.Helpers;

public sealed class GlobalExceptionMiddleware(RequestDelegate next, ILogger<GlobalExceptionMiddleware> logger)
{
    public async Task InvokeAsync(HttpContext context)
    {
        try { await next(context); }
        catch (Exception exception)
        {
            logger.LogError(exception, "Unhandled request error for {Path}", context.Request.Path);
            if (context.Response.HasStarted) throw;
            context.Response.Clear();
            context.Response.StatusCode = (int)HttpStatusCode.InternalServerError;
            context.Response.ContentType = "application/json";
            await context.Response.WriteAsync(JsonSerializer.Serialize(new
            {
                message = "The request could not be completed.", status = 500, data = (object?)null,
                totalPage = 0, pageSize = 10, pageNumber = 1, totalRecord = 0, returnId = (long?)null, errorCode = 500
            }));
        }
    }
}
