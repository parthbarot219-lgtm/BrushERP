using System.ComponentModel.DataAnnotations;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.Purchasing;

public class PurchaseRequisitionFields
{
    [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime RequisitionDate { get; init; }
    [Range(1,long.MaxValue)] public long MaterialId { get; init; }
    [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
    [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? RequiredBy { get; init; }
    [Required,StringLength(120)] public string RequestedBy { get; init; } = "";
    [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class PurchaseRequisitionListRequest : BaseListRequest { }
public sealed class PurchaseRequisitionInsertRequest : PurchaseRequisitionFields { }
public sealed class PurchaseRequisitionStatusRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Required] public string Status { get; init; } = ""; }
public sealed class PurchaseRequisitionConvertRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Range(1,long.MaxValue)] public long SupplierId { get; init; } [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; } [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ExpectedDate { get; init; } }
public class PurchaseOrderFields
{
    [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime OrderDate { get; init; }
    [Range(1,long.MaxValue)] public long SupplierId { get; init; }
    [Range(1,long.MaxValue)] public long MaterialId { get; init; }
    [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
    [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
    [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ExpectedDate { get; init; }
    [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class PurchaseOrderListRequest : BaseListRequest { }
public sealed class PurchaseOrderInsertRequest : PurchaseOrderFields { }
public sealed class PurchaseOrderStatusRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Required] public string Status { get; init; } = ""; }
public sealed class PurchaseGRNListRequest : BaseListRequest { }
public sealed class PurchaseGRNInsertRequest
{
    [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ReceiptDate { get; init; }
    [Range(1,long.MaxValue)] public long PurchaseOrderId { get; init; }
    [Range(typeof(decimal),"0.001","999999999999999")] public decimal ReceivedQuantity { get; init; }
    [Range(typeof(decimal),"0","999999999999999")] public decimal AcceptedQuantity { get; init; }
    [StringLength(80)] public string? ChallanNumber { get; init; }
    [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class PurchaseInvoiceListRequest : BaseListRequest { }
public sealed class PurchaseInvoiceInsertRequest
{
 [Range(1,long.MaxValue)] public long PurchaseOrderId { get; init; }
 [Required,StringLength(80)] public string InvoiceNumber { get; init; } = "";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime InvoiceDate { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal BilledQuantity { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal GstPercent { get; init; }
 [Range(1,long.MaxValue)] public long InventoryAccountId { get; init; }
 [Range(1,long.MaxValue)] public long InputTaxAccountId { get; init; }
 [Range(1,long.MaxValue)] public long PayableAccountId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? DueDate { get; init; }
}
public sealed class SupplierPaymentListRequest : BaseListRequest { }
public sealed class SupplierPaymentInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PaymentDate { get; init; }
 [Range(1,long.MaxValue)] public long SupplierId { get; init; }
 [Range(1,long.MaxValue)] public long? PurchaseInvoiceId { get; init; }
 [Required,StringLength(20)] public string Mode { get; init; } = "";
 [Range(typeof(decimal),"0.01","999999999999999")] public decimal Amount { get; init; }
 [Range(1,long.MaxValue)] public long PaymentAccountId { get; init; }
 [Range(1,long.MaxValue)] public long PayableAccountId { get; init; }
 [StringLength(120)] public string? Reference { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class PurchaseReturnListRequest : BaseListRequest { }
public sealed class PurchaseReturnInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ReturnDate { get; init; }
 [Range(1,long.MaxValue)] public long PurchaseOrderId { get; init; }
 [Range(1,long.MaxValue)] public long? PurchaseInvoiceId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Required,StringLength(20)] public string Reason { get; init; } = "";
 [StringLength(500)] public string? Remarks { get; init; }
}
