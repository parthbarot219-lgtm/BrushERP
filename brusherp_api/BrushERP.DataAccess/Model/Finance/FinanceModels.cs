using System.ComponentModel.DataAnnotations;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.Finance;

public sealed class AccountingVoucherListRequest:BaseListRequest { }
public sealed class AccountingVoucherInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime VoucherDate { get; init; }
 [Required,StringLength(16)] public string VoucherType { get; init; }="Journal";
 [Range(1,long.MaxValue)] public long DebitAccountId { get; init; }
 [Range(1,long.MaxValue)] public long CreditAccountId { get; init; }
 [Range(typeof(decimal),"0.01","999999999999999")] public decimal Amount { get; init; }
 [StringLength(10)] public string? PartyType { get; init; }
 [Range(1,long.MaxValue)] public long? PartyId { get; init; }
 [StringLength(6)] public string? PartySide { get; init; }
 [Required,StringLength(300)] public string Narration { get; init; }="";
 [StringLength(120)] public string? Reference { get; init; }
}
public sealed class PartyLedgerListRequest:BaseListRequest
{
 [Required,StringLength(10)] public string PartyType { get; init; }="Customer";
 [Range(1,long.MaxValue)] public long PartyId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? FromDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ToDate { get; init; }
}
public sealed class ExpenseListRequest:BaseListRequest { }
public sealed class ExpenseInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime ExpenseDate { get; init; }
 [Required,StringLength(80)] public string Category { get; init; }="";
 [Required,StringLength(20)] public string PaymentMode { get; init; }="Cash";
 [Range(typeof(decimal),"0.01","999999999999999")] public decimal Amount { get; init; }
 [Range(1,long.MaxValue)] public long ExpenseAccountId { get; init; }
 [Range(1,long.MaxValue)] public long PaymentAccountId { get; init; }
 [StringLength(500)] public string? Note { get; init; }
}
public sealed class GstReportRequest:BaseListRequest
{
 [Required,StringLength(10)] public string ReportType { get; init; }="All";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? FromDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ToDate { get; init; }
}
public sealed class TrialBalanceRequest:BaseListRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? FromDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ToDate { get; init; }
 [StringLength(20)] public string? AccountGroup { get; init; }
}

public sealed class WorkerAttendanceListRequest:BaseListRequest { }

public sealed class WorkerAttendanceInsertRequest
{
 [Range(1,long.MaxValue)] public long WorkerId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime AttendanceDate { get; init; }
 [Required,StringLength(20)] public string AttendanceStatus { get; init; }="Present";
 [Range(typeof(decimal),"0","24")] public decimal OverTimeHours { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class WorkerPaymentListRequest:BaseListRequest { }

public sealed class WorkerPaymentInsertRequest
{
 [Range(1,long.MaxValue)] public long WorkerId { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime PaymentDate { get; init; }
 [Required,StringLength(20)] public string PaymentType { get; init; }="Advance";
 [Required,StringLength(20)] public string PaymentMode { get; init; }="Cash";
 [Range(typeof(decimal),"0.01","999999999999999")] public decimal Amount { get; init; }
 [StringLength(120)] public string? Reference { get; init; }
 [StringLength(500)] public string? Remarks { get; init; }
 [Range(1,long.MaxValue)] public long WagesPayableAccountId { get; init; }
 [Range(1,long.MaxValue)] public long PaymentAccountId { get; init; }
}

public sealed class NotificationListRequest:BaseListRequest { }

public sealed class NotificationInsertRequest
{
 [Required,StringLength(40)] public string Category { get; init; }="";
 [Required,StringLength(160)] public string Title { get; init; }="";
 [Required,StringLength(500)] public string NotificationMessage { get; init; }="";
 [Required,StringLength(12)] public string Severity { get; init; }="Medium";
 [StringLength(40)] public string? ReferenceModule { get; init; }
 [Range(1,long.MaxValue)] public long? ReferenceId { get; init; }
}

public sealed class NotificationDoneRequest
{
 [Range(1,long.MaxValue)] public long Id { get; init; }
}

public sealed class AuditLogListRequest:BaseListRequest { }
public sealed class BackupListRequest:BaseListRequest { }

public sealed class BackupCreateRequest
{
 [Required,StringLength(160)] public string BackupName { get; init; }="";
 [Required,StringLength(20)] public string BackupType { get; init; }="Manifest";
 [Range(typeof(long),"0","9223372036854775807")] public long RecordCount { get; init; }
 [Required] public string ManifestJson { get; init; }="";
}

public sealed class FinancialStatementRequest:BaseListRequest
{
 [Required,StringLength(20)] public string ReportType { get; init; }="ProfitLoss";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? FromDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ToDate { get; init; }
}

public sealed class GstRegistrationListRequest:BaseListRequest { }
public sealed class GstRegistrationInsertRequest
{
 [Required,StringLength(30)] public string Gstin { get; init; }="";
 [Required,StringLength(160)] public string LegalName { get; init; }="";
 [StringLength(160)] public string? TradeName { get; init; }
 [Required,StringLength(80)] public string State { get; init; }="";
 [Required,StringLength(20)] public string RegistrationType { get; init; }="Regular";
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime RegistrationDate { get; init; }
 [Required,StringLength(20)] public string FilingFrequency { get; init; }="Monthly";
 [StringLength(500)] public string? Address { get; init; }
 [Required,StringLength(12)] public string Status { get; init; }="Active";
}

public sealed class GstRateListRequest:BaseListRequest { }
public sealed class GstRateInsertRequest
{
 [Range(typeof(decimal),"0","100")] public decimal Rate { get; init; }
 [Required,StringLength(160)] public string Description { get; init; }="";
 [Required,StringLength(12)] public string Status { get; init; }="Active";
}

public sealed class HsnMasterListRequest:BaseListRequest { }
public sealed class HsnMasterInsertRequest
{
 [Required,StringLength(20)] public string Hsn { get; init; }="";
 [Required,StringLength(160)] public string Description { get; init; }="";
 [Range(typeof(decimal),"0","100")] public decimal GstRate { get; init; }
 [Required,StringLength(20)] public string Uqc { get; init; }="";
}

public sealed class OtherGstEntryListRequest:BaseListRequest { }
public sealed class OtherGstEntryInsertRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime EntryDate { get; init; }
 [Required,StringLength(10)] public string EntryType { get; init; }="Output";
 [StringLength(160)] public string? Party { get; init; }
 [StringLength(30)] public string? Gstin { get; init; }
 [Range(typeof(decimal),"0","999999999999999")] public decimal Taxable { get; init; }
 [Range(typeof(decimal),"0","100")] public decimal GstPct { get; init; }
 [Required,StringLength(20)] public string TaxType { get; init; }="CGST+SGST";
 [StringLength(500)] public string? Remarks { get; init; }
}

public sealed class VoucherReverseRequest
{
 [Range(1,long.MaxValue)] public long Id { get; init; }
}

public sealed class WorkerPayrollRequest:BaseListRequest
{
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? FromDate { get; init; }
 [Range(typeof(DateTime),"1900-01-01","2100-12-31")] public DateTime? ToDate { get; init; }
}
