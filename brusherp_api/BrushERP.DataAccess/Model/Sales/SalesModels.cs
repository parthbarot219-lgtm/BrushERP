using System.ComponentModel.DataAnnotations;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.Sales;

public sealed class SalesQuotationListRequest:BaseListRequest { }
public sealed class SalesQuotationInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime QuotationDate { get; init; }
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal DiscountPercent { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ValidUntil { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class SalesPriceResolveRequest
{
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PriceDate { get; init; }
}
public sealed class SalesQuotationStatusRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Required,StringLength(12)] public string Status { get; init; }=""; }
public sealed class SalesOrderListRequest:BaseListRequest { }
public sealed class SalesOrderInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime OrderDate { get; init; }
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal DiscountPercent { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime DeliveryDate { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class SalesOrderFromQuoteRequest { [Range(1,long.MaxValue)] public long QuoteId { get; init; } [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime DeliveryDate { get; init; } }
public sealed class SalesOrderStatusRequest { [Range(1,long.MaxValue)] public long Id { get; init; } [Required,StringLength(24)] public string Status { get; init; }=""; }
public sealed class SalesInvoiceListRequest:BaseListRequest { }
public sealed class SalesInvoiceInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime InvoiceDate { get; init; }
 [Range(1,long.MaxValue)] public long SalesOrderId { get; init; }
 [Range(1,long.MaxValue)] public long BranchId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Range(1,long.MaxValue)] public long ReceivableAccountId { get; init; }
 [Range(1,long.MaxValue)] public long SalesAccountId { get; init; }
 [Range(1,long.MaxValue)] public long TaxAccountId { get; init; }
 [StringLength(300)] public string? BillingAddress { get; init; }
 [StringLength(300)] public string? ShippingAddress { get; init; }
}
public sealed class SalesReceiptListRequest:BaseListRequest { }
public sealed class SalesReceiptInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ReceiptDate { get; init; }
 [Range(1,long.MaxValue)] public long SalesInvoiceId { get; init; }
 [Required,StringLength(20)] public string PaymentMode { get; init; }="";
 [Range(typeof(decimal),"0.01","999999999999999")] public decimal Amount { get; init; }
 [Range(1,long.MaxValue)] public long PaymentAccountId { get; init; }
 [Range(1,long.MaxValue)] public long ReceivableAccountId { get; init; }
 [StringLength(120)] public string? Reference { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class DeliveryChallanListRequest:BaseListRequest { }
public sealed class DeliveryChallanInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ChallanDate { get; init; }
 [Range(1,long.MaxValue)] public long SalesOrderId { get; init; }
 [Range(1,long.MaxValue)] public long SalesInvoiceId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [StringLength(120)] public string? TransportName { get; init; }
 [StringLength(80)] public string? LRNumber { get; init; }
 [StringLength(30)] public string? VehicleNumber { get; init; }
 [Range(1,int.MaxValue)] public int ParcelCount { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal WeightKg { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal FreightAmount { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
public sealed class SalesReturnListRequest:BaseListRequest { }
public sealed class SalesReturnInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ReturnDate { get; init; }
 [Range(1,long.MaxValue)] public long DeliveryChallanId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Required,StringLength(10)] public string Condition { get; init; }="Good";
 [Required,StringLength(20)] public string Reason { get; init; }="Quality";
 [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class DealerPriceListRequest:BaseListRequest { }

public sealed class DealerPriceInsertRequest
{
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal DiscountPercent { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ValidFrom { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ValidUntil { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
 [Required,StringLength(12)] public string Status { get; init; }="Active";
}

public sealed class DealerPriceUpdateRequest
{
 [Range(1,long.MaxValue)] public long Id { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal DiscountPercent { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ValidFrom { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ValidUntil { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
 [Required,StringLength(12)] public string Status { get; init; }="Active";
}

public sealed class PaymentFollowUpListRequest:BaseListRequest { }

public sealed class PaymentFollowUpInsertRequest
{
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime FollowUpDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PromisedDate { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal PromisedAmount { get; init; }
 [StringLength(500)] public string? Note { get; init; }
 [Required,StringLength(12)] public string Status { get; init; }="Open";
}

public sealed class PaymentFollowUpUpdateRequest
{
 [Range(1,long.MaxValue)] public long Id { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PromisedDate { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal PromisedAmount { get; init; }
 [StringLength(500)] public string? Note { get; init; }
 [Required,StringLength(12)] public string Status { get; init; }="Open";
}

public sealed class PosSaleInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime InvoiceDate { get; init; }
 [Range(1,long.MaxValue)] public long BranchId { get; init; }
 [Range(1,long.MaxValue)] public long CustomerId { get; init; }
 [Range(1,long.MaxValue)] public long ProductId { get; init; }
 [Range(typeof(decimal),"0.001","999999999999999")] public decimal Quantity { get; init; }
 [Range(typeof(decimal),"0","99999999999999")] public decimal Rate { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal DiscountPercent { get; init; }
 [StringLength(80)] public string? Barcode { get; init; }
 [Required,StringLength(20)] public string PaymentMode { get; init; }="Cash";
 [Range(typeof(decimal),"0","999999999999999")] public decimal PaidAmount { get; init; }
 [Range(1,long.MaxValue)] public long? PaymentAccountId { get; init; }
 [Range(1,long.MaxValue)] public long ReceivableAccountId { get; init; }
 [Range(1,long.MaxValue)] public long SalesAccountId { get; init; }
 [Range(1,long.MaxValue)] public long TaxAccountId { get; init; }
 [StringLength(120)] public string? Reference { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}
