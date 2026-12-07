namespace BrushERP.DataAccess.Model.Common;

public sealed record ApiResponse<T>(
    string Message,
    short Status,
    T? Data,
    int TotalPage = 0,
    int PageSize = 10,
    int PageNumber = 1,
    long TotalRecord = 0,
    long? ReturnId = null,
    int ErrorCode = 0);
