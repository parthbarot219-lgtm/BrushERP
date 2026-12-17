using System.ComponentModel.DataAnnotations;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.RawMaterial;

public sealed class RawMaterialListRequest : BaseListRequest { }

public class RawMaterialFields
{
    [Required, StringLength(50)] public string Code { get; init; } = "";
    [Required, StringLength(160)] public string Name { get; init; } = "";
    [Required] public string Category { get; init; } = "";
    [Range(1, long.MaxValue)] public long? CategoryId { get; init; }
    [Range(1, long.MaxValue)] public long? SubcategoryId { get; init; }
    [Required] public string Unit { get; init; } = "";
    [Range(0, 99999999999999)] public decimal PurchaseRate { get; init; }
    [Range(0, 100)] public decimal GstPercent { get; init; }
    [StringLength(20)] public string? Hsn { get; init; }
    [Range(0, 999999999999999)] public decimal MinimumStock { get; init; }
    [Range(0, 999999999999999)] public decimal OpeningStock { get; init; }
    [StringLength(160)] public string? PreferredSupplier { get; init; }
    [Range(1, long.MaxValue)] public long? PreferredSupplierId { get; init; }
    [StringLength(120)] public string? StorageLocation { get; init; }
    [Required] public string Status { get; init; } = "Active";
}

public sealed class RawMaterialInsertRequest : RawMaterialFields { }

public sealed class RawMaterialUpdateRequest : RawMaterialFields
{
    [Range(1, long.MaxValue)] public long Id { get; init; }
}

public sealed record RawMaterialSupplierOption(long Id, string Name, string Status);

public sealed record RawMaterialResponse(
    long Id, string Code, string Name, string Category, long CategoryId, long? SubcategoryId, string? Subcategory, string Unit,
    decimal PurchaseRate, decimal GstPercent, string? Hsn, decimal MinimumStock,
    decimal OpeningStock, string? PreferredSupplier, long? PreferredSupplierId, string? StorageLocation,
    string Status, DateTime CreatedAt, DateTime? UpdatedAt);
