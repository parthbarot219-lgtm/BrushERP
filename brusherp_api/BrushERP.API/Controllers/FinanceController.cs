using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Finance;
using BrushERP.DataRepository.Repository.Finance;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/Finance")]
[ApiController]
[Authorize]
[ModulePermission("accounting")]
public sealed class FinanceController(IFinanceRepository repository):ControllerBase
{
 private long? UserId=>long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;
 [HttpPost("vouchers/list")] public async Task<IActionResult> Vouchers([FromBody]AccountingVoucherListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetVouchers(r));
 [HttpPost("vouchers")] public async Task<IActionResult> CreateVoucher([FromBody]AccountingVoucherInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateVoucher(r,UserId));
 [HttpPost("party-ledger/list")] public async Task<IActionResult> PartyLedger([FromBody]PartyLedgerListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetPartyLedger(r));
 [HttpPost("expenses/list")] public async Task<IActionResult> Expenses([FromBody]ExpenseListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetExpenses(r));
 [HttpPost("expenses")] public async Task<IActionResult> CreateExpense([FromBody]ExpenseInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateExpense(r,UserId));
 [HttpPost("gst/report")] public async Task<IActionResult> GstReport([FromBody]GstReportRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetGstReport(r));
 [HttpPost("reports/trial-balance")] public async Task<IActionResult> TrialBalance([FromBody]TrialBalanceRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetTrialBalance(r));
 [HttpPost("workers/attendance/list")] public async Task<IActionResult> WorkerAttendance([FromBody]WorkerAttendanceListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetWorkerAttendance(r));
 [HttpPost("workers/attendance")] public async Task<IActionResult> CreateWorkerAttendance([FromBody]WorkerAttendanceInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateWorkerAttendance(r,UserId));
 [HttpPost("workers/payments/list")] public async Task<IActionResult> WorkerPayments([FromBody]WorkerPaymentListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetWorkerPayments(r));
 [HttpPost("workers/payments")] public async Task<IActionResult> CreateWorkerPayment([FromBody]WorkerPaymentInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateWorkerPayment(r,UserId));
 [HttpPost("notifications/list")] public async Task<IActionResult> Notifications([FromBody]NotificationListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetNotifications(r));
 [HttpPost("notifications")] public async Task<IActionResult> CreateNotification([FromBody]NotificationInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateNotification(r,UserId));
 [HttpPut("notifications/done")] public async Task<IActionResult> MarkNotificationDone([FromBody]NotificationDoneRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.MarkNotificationDone(r,UserId));
 [HttpPost("audit-log/list")] public async Task<IActionResult> AuditLog([FromBody]AuditLogListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetAuditLog(r));
 [HttpPost("backups/list")] public async Task<IActionResult> Backups([FromBody]BackupListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetBackups(r));
 [HttpPost("backups")] public async Task<IActionResult> CreateBackup([FromBody]BackupCreateRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateBackup(r,UserId));
 [HttpPost("financial-statements")] public async Task<IActionResult> FinancialStatements([FromBody]FinancialStatementRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetFinancialStatements(r));
 [HttpPost("notifications/generate")] public async Task<IActionResult> GenerateNotifications()=>ApiResponseHelper.HandleApiResponse(await repository.GenerateNotifications(UserId));
 [HttpPost("gst/registrations/list")] public async Task<IActionResult> GstRegistrations([FromBody]GstRegistrationListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetGstRegistrations(r));
 [HttpPost("gst/registrations")] public async Task<IActionResult> CreateGstRegistration([FromBody]GstRegistrationInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateGstRegistration(r,UserId));
 [HttpPost("gst/rates/list")] public async Task<IActionResult> GstRates([FromBody]GstRateListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetGstRates(r));
 [HttpPost("gst/rates")] public async Task<IActionResult> CreateGstRate([FromBody]GstRateInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateGstRate(r,UserId));
 [HttpPost("gst/hsn/list")] public async Task<IActionResult> HsnMasters([FromBody]HsnMasterListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetHsnMasters(r));
 [HttpPost("gst/hsn")] public async Task<IActionResult> CreateHsnMaster([FromBody]HsnMasterInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateHsnMaster(r,UserId));
 [HttpPost("gst/other/list")] public async Task<IActionResult> OtherGstEntries([FromBody]OtherGstEntryListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetOtherGstEntries(r));
 [HttpPost("gst/other")] public async Task<IActionResult> CreateOtherGstEntry([FromBody]OtherGstEntryInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateOtherGstEntry(r,UserId));
 [HttpPost("vouchers/{id:long}/reverse")] public async Task<IActionResult> ReverseVoucher(long id)=>ApiResponseHelper.HandleApiResponse(await repository.ReverseVoucher(new VoucherReverseRequest{Id=id},UserId));
 [HttpPost("workers/payroll")] public async Task<IActionResult> WorkerPayroll([FromBody]WorkerPayrollRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetWorkerPayroll(r));
}
