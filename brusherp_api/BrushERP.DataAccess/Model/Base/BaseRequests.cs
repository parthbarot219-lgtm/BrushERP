using System.ComponentModel.DataAnnotations;

namespace BrushERP.DataAccess.Model.Base;

public class BaseListRequest
{
    public string? SearchValue { get; init; }
    public string? SortColumn { get; init; }
    public string? SortDirection { get; init; }
    [Range(1, 200)] public int PageSize { get; init; } = 10;
    [Range(1, int.MaxValue)] public int PageNo { get; init; } = 1;
}

public sealed class BaseIdRequest
{
    [Range(1, long.MaxValue)] public long Id { get; init; }
}
