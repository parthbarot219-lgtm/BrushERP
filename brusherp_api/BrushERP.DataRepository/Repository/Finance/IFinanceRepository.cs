using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Finance;

namespace BrushERP.DataRepository.Repository.Finance;

public interface IFinanceRepository
{
 Task<ApiResponse<JsonElement>> GetVouchers(AccountingVoucherListRequest request);
 Task<ApiResponse<JsonElement>> CreateVoucher(AccountingVoucherInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetPartyLedger(PartyLedgerListRequest request);
 Task<ApiResponse<JsonElement>> GetExpenses(ExpenseListRequest request);
 Task<ApiResponse<JsonElement>> CreateExpense(ExpenseInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetGstReport(GstReportRequest request);
 Task<ApiResponse<JsonElement>> GetTrialBalance(TrialBalanceRequest request);
 Task<ApiResponse<JsonElement>> GetWorkerAttendance(WorkerAttendanceListRequest request);
 Task<ApiResponse<JsonElement>> CreateWorkerAttendance(WorkerAttendanceInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetWorkerPayments(WorkerPaymentListRequest request);
 Task<ApiResponse<JsonElement>> CreateWorkerPayment(WorkerPaymentInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetNotifications(NotificationListRequest request);
 Task<ApiResponse<JsonElement>> CreateNotification(NotificationInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> MarkNotificationDone(NotificationDoneRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetAuditLog(AuditLogListRequest request);
 Task<ApiResponse<JsonElement>> GetBackups(BackupListRequest request);
 Task<ApiResponse<JsonElement>> CreateBackup(BackupCreateRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetFinancialStatements(FinancialStatementRequest request);
 Task<ApiResponse<JsonElement>> GenerateNotifications(long? userId);
 Task<ApiResponse<JsonElement>> GetGstRegistrations(GstRegistrationListRequest request);
 Task<ApiResponse<JsonElement>> CreateGstRegistration(GstRegistrationInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetGstRates(GstRateListRequest request);
 Task<ApiResponse<JsonElement>> CreateGstRate(GstRateInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetHsnMasters(HsnMasterListRequest request);
 Task<ApiResponse<JsonElement>> CreateHsnMaster(HsnMasterInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetOtherGstEntries(OtherGstEntryListRequest request);
 Task<ApiResponse<JsonElement>> CreateOtherGstEntry(OtherGstEntryInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ReverseVoucher(VoucherReverseRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetWorkerPayroll(WorkerPayrollRequest request);
}
