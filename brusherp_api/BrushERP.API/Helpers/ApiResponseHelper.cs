using BrushERP.DataAccess.Model.Common;
using Microsoft.AspNetCore.Mvc;

namespace BrushERP.API.Helpers;

public static class ApiResponseHelper
{
    public static IActionResult HandleApiResponse<T>(ApiResponse<T> response) =>
        new ObjectResult(response) { StatusCode = response.Status };
}
