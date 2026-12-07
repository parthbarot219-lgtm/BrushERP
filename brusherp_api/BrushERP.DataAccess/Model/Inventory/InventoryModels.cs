using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.Inventory;

public sealed class RawMaterialMovementListRequest : BaseListRequest
{
    [Range(1, long.MaxValue)] public long? MaterialId { get; init; }
}

public sealed class RawMaterialMovementInsertRequest
{
    [Range(1, long.MaxValue)] public long MaterialId { get; init; }
    [Range(typeof(DateTime), "1900-01-01", "2100-12-31")] public DateTime MovementDate { get; init; }
    [Required, StringLength(30)] public string MovementType { get; init; } = "";
    [Range(typeof(decimal), "0.001", "999999999999999")] public decimal Quantity { get; init; }
    [Range(typeof(decimal), "0", "99999999999999")] public decimal Rate { get; init; }
    [StringLength(120)] public string? Reference { get; init; }
    [StringLength(120)] public string? FromLocation { get; init; }
    [StringLength(120)] public string? ToLocation { get; init; }
    [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class PhysicalVerificationListRequest : BaseListRequest { }

public class PhysicalVerificationFields
{
    [Range(typeof(DateTime), "1900-01-01", "2100-12-31")] public DateTime VerificationDate { get; init; }
    [Range(1, long.MaxValue)] public long MaterialId { get; init; }
    [Range(typeof(decimal), "0", "999999999999999")] public decimal CountedQuantity { get; init; }
    [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class PhysicalVerificationInsertRequest : PhysicalVerificationFields { }

public sealed class PhysicalVerificationUpdateRequest : PhysicalVerificationFields
{
    [Range(1, long.MaxValue)] public long Id { get; init; }
}

public sealed class FinishedGoodsMovementListRequest : BaseListRequest
{
    [Range(1, long.MaxValue)] public long? ProductId { get; init; }
}

public sealed class FinishedGoodsMovementInsertRequest
{
    [Range(1, long.MaxValue)] public long ProductId { get; init; }
    [Range(typeof(DateTime), "1900-01-01", "2100-12-31")] public DateTime MovementDate { get; init; }
    [Required, StringLength(30)] public string MovementType { get; init; } = "";
    [Range(typeof(decimal), "0.001", "999999999999999")] public decimal Quantity { get; init; }
    [Required, StringLength(10)] public string Condition { get; init; } = "NA";
    [StringLength(120)] public string? Reference { get; init; }
    [StringLength(80)] public string? Barcode { get; init; }
    [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class BarcodeLookupRequest
{
    [Required, StringLength(80)] public string Barcode { get; init; } = "";
}
