using System.ComponentModel.DataAnnotations;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.Manufacturing;

public sealed class BomListRequest:BaseListRequest { }
public sealed class PackagingConfigurationListRequest:BaseListRequest { }
public sealed class PackagingConfigurationInsertRequest
{
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Required,StringLength(100)] public string ConfigurationName { get; init; }="";
 [Range(1,long.MaxValue)] public long? CustomerId { get; init; }
 [Required,StringLength(20)] public string IndividualPackType { get; init; }="";
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal PiecesPerBox { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal BoxesPerCarton { get; init; }
}
public sealed class PackagingBomListRequest:BaseListRequest { }
public sealed class PackingEntryListRequest:BaseListRequest { }
public sealed class PackingEntryInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime EntryDate { get; init; }
 [Range(1,long.MaxValue)] public long ConfigurationId { get; init; }
 [Range(typeof(decimal),"1","999999999999999")] public decimal PiecesPacked { get; init; }
 [Range(1,long.MaxValue)] public long? WorkerId { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class PackagingBomInsertRequest
{
 [Range(1,long.MaxValue)] public long ConfigurationId { get; init; }
 [Range(1,long.MaxValue)] public long MaterialId { get; init; }
 [Required,StringLength(12)] public string Level { get; init; }="";
 [Range(typeof(decimal),"0.000001","999999999999")] public decimal QuantityPerUnit { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal WastagePercent { get; init; }
}
public sealed class BomInsertRequest
{
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Required,StringLength(30)] public string Version { get; init; }="";
 [Range(1,long.MaxValue)] public long MaterialId { get; init; }
 [Range(typeof(decimal),"0.000001","999999999999")] public decimal QuantityPerPiece { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal WastagePercent { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal LabourPerPiece { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime EffectiveDate { get; init; }
}
public sealed class ProductionOrderListRequest:BaseListRequest { }
public sealed class JobCardListRequest:BaseListRequest { }
public sealed class ManualJobCardInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime OrderDate { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [StringLength(50)] public string? Size { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Required,StringLength(30)] public string BomVersion { get; init; }="";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PlannedStart { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ExpectedCompletion { get; init; }
 [Range(1,long.MaxValue)] public long? WorkerId { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class ProductionOrderInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime OrderDate { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [StringLength(50)] public string? Size { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Required,StringLength(30)] public string BomVersion { get; init; }="";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PlannedStart { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ExpectedCompletion { get; init; }
 [Range(1,long.MaxValue)] public long? WorkerId { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class ProductionOrderStatusRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Required,StringLength(30)] public string Status { get; init; }=""; }
public sealed class MaterialIssueListRequest { [Range(1,long.MaxValue)] public long ProductionOrderId { get; init; } }
public sealed class MaterialIssuePostRequest { [Range(1,long.MaxValue)] public long ProductionOrderId { get; init; } [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime IssueDate { get; init; } }
public sealed class MaterialIssueAdjustmentListRequest { [Range(1,long.MaxValue)] public long MaterialIssueId { get; init; } }
public sealed class MaterialIssueAdjustmentInsertRequest
{
 [Range(1,long.MaxValue)] public long MaterialIssueId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime AdjustmentDate { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal ReturnedQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal WastageQuantity { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class ProductionEntryListRequest:BaseListRequest { }
public sealed class ProductionEntryInsertRequest
{
 [Range(1,long.MaxValue)] public long ProductionOrderId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime EntryDate { get; init; }
 [Range(1,long.MaxValue)] public long? WorkerId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal ProducedQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal AcceptedQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal WastageQuantity { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal LabourCharges { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class QualityInspectionListRequest:BaseListRequest { }
public sealed class QualityCheckpointListRequest { [Range(1,long.MaxValue)] public long QualityInspectionId { get; init; } }
public sealed class QualityCheckpointInsertRequest
{
 [Range(1,long.MaxValue)] public long QualityInspectionId { get; init; }
 [Required,StringLength(80)] public string CheckpointName { get; init; }="";
 [Required,StringLength(20)] public string Result { get; init; }="";
 [Range(typeof(decimal),"0","999999999999999")] public decimal DefectQuantity { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class QualityInspectionInsertRequest
{
 [Range(1,long.MaxValue)] public long ProductionOrderId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime InspectionDate { get; init; }
 [Required,StringLength(120)] public string Inspector { get; init; }="";
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal InspectedQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal PassedQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal ReworkQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal RejectedQuantity { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class ReworkListRequest { [Range(1,long.MaxValue)] public long QualityInspectionId { get; init; } }
public sealed class ReworkInsertRequest
{
 [Range(1,long.MaxValue)] public long QualityInspectionId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime EntryDate { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal ReworkedOkQuantity { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal FailedQuantity { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
