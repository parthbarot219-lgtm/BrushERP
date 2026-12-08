using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Finance;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.Finance;

public sealed class FinanceRepository:IFinanceRepository
{
 private static JsonElement Json(string? value){using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(value)?"null":value);return d.RootElement.Clone();}
 private static DynamicParameters Outputs(object? values=null,bool id=false){var p=new DynamicParameters(values);if(id)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);return p;}
 private static async Task<ApiResponse<JsonElement>> List(string procedure,BaseListRequest request,object? filters=null){var values=new DynamicParameters(filters);values.Add("SearchValue",request.SearchValue);values.Add("PageSize",request.PageSize);values.Add("PageNo",request.PageNo);var p=Outputs(values);p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)request.PageSize),request.PageSize,request.PageNo,total);}
 private static async Task<ApiResponse<JsonElement>> Mutate(string procedure,DynamicParameters p,bool returnId=true){if(returnId)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");var id=returnId?ok?p.Get<long?>("ReturnId"):null:null;return new(p.Get<string>("Message"),(short)(ok?200:400),Json("null"),ReturnId:id,ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> GetVouchers(AccountingVoucherListRequest r)=>List("dbo.USP_ACCOUNTINGVOUCHER_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateVoucher(AccountingVoucherInsertRequest r,long? u)=>Mutate("dbo.USP_ACCOUNTINGVOUCHER_INSERT",Outputs(new{r.VoucherDate,r.VoucherType,r.DebitAccountId,r.CreditAccountId,r.Amount,r.PartyType,r.PartyId,r.PartySide,r.Narration,r.Reference,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetPartyLedger(PartyLedgerListRequest r)=>List("dbo.USP_PARTYLEDGER_LIST",r,new{r.PartyType,r.PartyId,r.FromDate,r.ToDate});
 public Task<ApiResponse<JsonElement>> GetExpenses(ExpenseListRequest r)=>List("dbo.USP_EXPENSE_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateExpense(ExpenseInsertRequest r,long? u)=>Mutate("dbo.USP_EXPENSE_INSERT",Outputs(new{r.ExpenseDate,r.Category,r.PaymentMode,r.Amount,r.ExpenseAccountId,r.PaymentAccountId,r.Note,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetGstReport(GstReportRequest r)=>List("dbo.USP_GST_REPORT",r,new{r.ReportType,r.FromDate,r.ToDate});
 public Task<ApiResponse<JsonElement>> GetTrialBalance(TrialBalanceRequest r)=>List("dbo.USP_TRIALBALANCE_REPORT",r,new{r.FromDate,r.ToDate,r.AccountGroup});
 public Task<ApiResponse<JsonElement>> GetWorkerAttendance(WorkerAttendanceListRequest r)=>List("dbo.USP_WORKERATTENDANCE_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateWorkerAttendance(WorkerAttendanceInsertRequest r,long? u)=>Mutate("dbo.USP_WORKERATTENDANCE_INSERT",Outputs(new{r.WorkerId,r.AttendanceDate,r.AttendanceStatus,r.OverTimeHours,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetWorkerPayments(WorkerPaymentListRequest r)=>List("dbo.USP_WORKERPAYMENT_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateWorkerPayment(WorkerPaymentInsertRequest r,long? u)=>Mutate("dbo.USP_WORKERPAYMENT_INSERT",Outputs(new{r.WorkerId,r.PaymentDate,r.PaymentType,r.PaymentMode,r.Amount,r.Reference,r.Remarks,r.WagesPayableAccountId,r.PaymentAccountId,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetNotifications(NotificationListRequest r)=>List("dbo.USP_ERPNOTIFICATION_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateNotification(NotificationInsertRequest r,long? u)=>Mutate("dbo.USP_ERPNOTIFICATION_INSERT",Outputs(new{r.Category,r.Title,NotificationMessage=r.NotificationMessage,r.Severity,r.ReferenceModule,r.ReferenceId,UserId=u}));
 public Task<ApiResponse<JsonElement>> MarkNotificationDone(NotificationDoneRequest r,long? u)=>Mutate("dbo.USP_ERPNOTIFICATION_DONE",Outputs(new{r.Id,UserId=u}),false);
 public Task<ApiResponse<JsonElement>> GetAuditLog(AuditLogListRequest r)=>List("dbo.USP_AUDITLOG_LIST",r);
 public Task<ApiResponse<JsonElement>> GetBackups(BackupListRequest r)=>List("dbo.USP_ERPBACKUP_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateBackup(BackupCreateRequest r,long? u)=>Mutate("dbo.USP_ERPBACKUP_CREATE",Outputs(new{r.BackupName,r.BackupType,r.RecordCount,r.ManifestJson,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetFinancialStatements(FinancialStatementRequest r)=>List("dbo.USP_FINANCIALSTATEMENT_REPORT",r,new{r.ReportType,r.FromDate,r.ToDate});
 public Task<ApiResponse<JsonElement>> GenerateNotifications(long? u){var p=Outputs(new{UserId=u},false);p.Add("GeneratedCount",dbType:DbType.Int32,direction:ParameterDirection.Output);return Mutate("dbo.USP_ERPNOTIFICATION_GENERATE",p,false);}
 public async Task<ApiResponse<JsonElement>> GetGstRegistrations(GstRegistrationListRequest r)
 {await using var db=DBConnection.CreateConnection();var p=Outputs(new{r.PageSize,r.PageNo});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_GSTREGISTRATION_LIST",p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);}
 public async Task<ApiResponse<JsonElement>> CreateGstRegistration(GstRegistrationInsertRequest r,long? u)
 {return await Mutate("dbo.USP_GSTREGISTRATION_INSERT",Outputs(new{r.Gstin,r.LegalName,r.TradeName,r.State,r.RegistrationType,r.RegistrationDate,r.FilingFrequency,r.Address,r.Status,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> GetGstRates(GstRateListRequest r)
 {await using var db=DBConnection.CreateConnection();var p=Outputs(new{r.PageSize,r.PageNo});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_GSTRATE_LIST",p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);}
 public async Task<ApiResponse<JsonElement>> CreateGstRate(GstRateInsertRequest r,long? u)
 {return await Mutate("dbo.USP_GSTRATE_INSERT",Outputs(new{r.Rate,r.Description,r.Status,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> GetHsnMasters(HsnMasterListRequest r)
 {await using var db=DBConnection.CreateConnection();var p=Outputs(new{r.PageSize,r.PageNo});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_HSNMASTER_LIST",p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);}
 public async Task<ApiResponse<JsonElement>> CreateHsnMaster(HsnMasterInsertRequest r,long? u)
 {return await Mutate("dbo.USP_HSNMASTER_INSERT",Outputs(new{r.Hsn,r.Description,r.GstRate,r.Uqc,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> GetOtherGstEntries(OtherGstEntryListRequest r)
 {await using var db=DBConnection.CreateConnection();var p=Outputs(new{r.PageSize,r.PageNo});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_OTHERGSTENTRY_LIST",p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);}
 public async Task<ApiResponse<JsonElement>> CreateOtherGstEntry(OtherGstEntryInsertRequest r,long? u)
 {return await Mutate("dbo.USP_OTHERGSTENTRY_INSERT",Outputs(new{r.EntryDate,r.EntryType,r.Party,r.Gstin,r.Taxable,r.GstPct,r.TaxType,r.Remarks,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> ReverseVoucher(VoucherReverseRequest r,long? u)
 {return await Mutate("dbo.USP_ACCOUNTINGVOUCHER_REVERSE",Outputs(new{r.Id,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> GetWorkerPayroll(WorkerPayrollRequest r)
 {
  await using var db=DBConnection.CreateConnection();var p=new DynamicParameters(new{r.FromDate,r.ToDate});
  p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
  await db.ExecuteAsync("dbo.USP_WORKER_PAYROLL_INLINE",p,commandType:CommandType.StoredProcedure);
  return new(p.Get<string>("Message"),(short)(p.Get<bool>("IsSucceeded")?200:400),Json(p.Get<string>("ResultJson")),ErrorCode:p.Get<bool>("IsSucceeded")?0:1);
 }
}
