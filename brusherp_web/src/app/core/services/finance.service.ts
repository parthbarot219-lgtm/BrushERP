import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';
import { PageRequest } from './inventory.service';

export interface AccountingVoucher { id:number; voucherNumber:string; voucherDate:string; voucherType:string; debitAccountId:number; debitAccountCode:string; debitAccountName:string; creditAccountId:number; creditAccountCode:string; creditAccountName:string; amount:number; partyType:string|null; partyId:number|null; partyName:string|null; partySide:string|null; narration:string; reference:string|null; sourceComponent:string|null; isReversed?:boolean; reversalVoucherId?:number|null; originalVoucherId?:number|null }
export interface PartyLedgerEntry { transactionDate:string; reference:string; description:string; debit:number; credit:number; balance:number; balanceSide:string }
export interface PartyLedger { partyType:string; partyId:number; partyName:string; openingBalance:number; openingSide:string; entries:PartyLedgerEntry[] }
export interface Expense { id:number; expenseNumber:string; expenseDate:string; category:string; paymentMode:string; amount:number; note:string|null; expenseAccountId:number|null; expenseAccountCode:string|null; expenseAccountName:string|null; paymentAccountId:number|null; paymentAccountCode:string|null; paymentAccountName:string|null; voucherNumber:string|null; createdAt:string }
export interface GstTransaction { reportType:string; documentType:string; documentNumber:string; transactionDate:string; partyName:string; gstRate:number; taxableAmount:number; taxAmount:number; cgstAmount:number|null; sgstAmount:number|null; igstAmount:number|null; taxSplitAvailable:boolean }
export interface GstReport { records:GstTransaction[]; totals:{inputTax:number;outputTax:number;netTax:number;inputTaxable:number;outputTaxable:number} }
export interface TrialBalanceRow { accountId:number; code:string; name:string; accountGroup:string; openingDebit:number; openingCredit:number; periodDebit:number; periodCredit:number; closingDebit:number; closingCredit:number }
export interface TrialBalance { fromDate:string|null; toDate:string|null; entries:TrialBalanceRow[]; totals:{openingDebit:number;openingCredit:number;periodDebit:number;periodCredit:number;closingDebit:number;closingCredit:number;difference:number} }
export interface WorkerAttendance { id:number; workerId:number; workerName:string; attendanceDate:string; attendanceStatus:string; overTimeHours:number; remarks:string|null; createdAt:string }
export interface WorkerPayment { id:number; workerId:number; workerName:string; paymentDate:string; paymentType:string; paymentMode:string; amount:number; reference:string|null; remarks:string|null; voucherId:number|null; createdAt:string }
export interface ErpNotification { id:number; category:string; title:string; message:string; severity:string; status:string; referenceModule:string|null; referenceId:number|null; createdAt:string; updatedAt:string|null }
export interface AuditLogEntry { id:number; userId:number|null; module:string; recordReference:string; action:string; details:string|null; occurredAt:string }
export interface BackupRecord { id:number; backupName:string; backupType:string; recordCount:number; manifestJson:string; createdAt:string }
export interface FinancialStatementLine { code:string; name:string; accountGroup:string; category:string; amount:number }
export interface FinancialStatement { reportType:string; fromDate:string|null; toDate:string|null; asOfDate:string|null; lines:FinancialStatementLine[]; totals:{income?:number;expenses?:number;netProfit?:number;assets?:number;liabilities?:number;capital?:number;retainedEarnings?:number;liabilitiesAndCapital?:number;difference?:number;operatingActivity?:number;investingActivity?:number;financingActivity?:number;netCashFlow?:number} }
export interface GstRegistration { id:number; gstin:string; legalName:string; tradeName:string|null; state:string; registrationType:string; registrationDate:string; filingFrequency:string; address:string|null; status:string }
export interface GstRateRow { id:number; rate:number; description:string; status:string }
export interface HsnRow { id:number; hsn:string; description:string; gstRate:number; uqc:string }
export interface OtherGstEntry { id:number; entryDate:string; entryType:string; party:string|null; gstin:string|null; taxable:number; gstPct:number; taxType:string; remarks:string|null }
export interface WorkerPayroll { workerId:number; workerName:string; payType:string; monthlySalary:number; pieceRate:number; attendanceDays:number; overtimeHours:number; pieceQuantity:number; earned:number; paid:number; pending:number }

@Injectable({providedIn:'root'})
export class FinanceService {
 constructor(private readonly http:HttpClient){}
 private url(path:string):string{return `${APIURL}/Finance/${path}`;}
 vouchers(request:PageRequest){return this.http.post<ApiResponse<AccountingVoucher[]>>(this.url('vouchers/list'),request);}
 createVoucher(value:{voucherDate:string;voucherType:string;debitAccountId:number;creditAccountId:number;amount:number;partyType:string|null;partyId:number|null;partySide:string|null;narration:string;reference:string}){return this.http.post<ApiResponse<unknown>>(this.url('vouchers'),value);}
 partyLedger(request:PageRequest&{partyType:string;partyId:number;fromDate:string|null;toDate:string|null}){return this.http.post<ApiResponse<PartyLedger>>(this.url('party-ledger/list'),request);}
 expenses(request:PageRequest){return this.http.post<ApiResponse<Expense[]>>(this.url('expenses/list'),request);}
 createExpense(value:{expenseDate:string;category:string;paymentMode:string;amount:number;expenseAccountId:number;paymentAccountId:number;note:string}){return this.http.post<ApiResponse<unknown>>(this.url('expenses'),value);}
 gstReport(request:PageRequest&{reportType:string;fromDate:string|null;toDate:string|null}){return this.http.post<ApiResponse<GstReport>>(this.url('gst/report'),request);}
 trialBalance(request:PageRequest&{fromDate:string|null;toDate:string|null;accountGroup:string|null}){return this.http.post<ApiResponse<TrialBalance>>(this.url('reports/trial-balance'),request);}
 workerAttendance(request:PageRequest){return this.http.post<ApiResponse<WorkerAttendance[]>>(this.url('workers/attendance/list'),request);}
 createWorkerAttendance(value:{workerId:number;attendanceDate:string;attendanceStatus:string;overTimeHours:number;remarks:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('workers/attendance'),value);}
 workerPayments(request:PageRequest){return this.http.post<ApiResponse<WorkerPayment[]>>(this.url('workers/payments/list'),request);}
 createWorkerPayment(value:{workerId:number;paymentDate:string;paymentType:string;paymentMode:string;amount:number;reference:string|null;remarks:string|null;wagesPayableAccountId:number;paymentAccountId:number}){return this.http.post<ApiResponse<unknown>>(this.url('workers/payments'),value);}
 notifications(request:PageRequest){return this.http.post<ApiResponse<ErpNotification[]>>(this.url('notifications/list'),request);}
 createNotification(value:{category:string;title:string;notificationMessage:string;severity:string;referenceModule:string|null;referenceId:number|null}){return this.http.post<ApiResponse<unknown>>(this.url('notifications'),value);}
 markNotificationDone(id:number){return this.http.put<ApiResponse<unknown>>(this.url('notifications/done'),{id});}
 generateNotifications(){return this.http.post<ApiResponse<unknown>>(this.url('notifications/generate'),{});}
 auditLog(request:PageRequest){return this.http.post<ApiResponse<AuditLogEntry[]>>(this.url('audit-log/list'),request);}
 backups(request:PageRequest){return this.http.post<ApiResponse<BackupRecord[]>>(this.url('backups/list'),request);}
 createBackup(value:{backupName:string;backupType:string;recordCount:number;manifestJson:string}){return this.http.post<ApiResponse<unknown>>(this.url('backups'),value);}
 financialStatements(request:PageRequest&{reportType:string;fromDate:string|null;toDate:string|null}){return this.http.post<ApiResponse<FinancialStatement>>(this.url('financial-statements'),request);}
 gstRegistrations(request:PageRequest){return this.http.post<ApiResponse<GstRegistration[]>>(this.url('gst/registrations/list'),request);}
 createGstRegistration(value:{gstin:string;legalName:string;tradeName:string|null;state:string;registrationType:string;registrationDate:string;filingFrequency:string;address:string|null;status:string}){return this.http.post<ApiResponse<unknown>>(this.url('gst/registrations'),value);}
 gstRates(request:PageRequest){return this.http.post<ApiResponse<GstRateRow[]>>(this.url('gst/rates/list'),request);}
 createGstRate(value:{rate:number;description:string;status:string}){return this.http.post<ApiResponse<unknown>>(this.url('gst/rates'),value);}
 hsnMasters(request:PageRequest){return this.http.post<ApiResponse<HsnRow[]>>(this.url('gst/hsn/list'),request);}
 createHsnMaster(value:{hsn:string;description:string;gstRate:number;uqc:string}){return this.http.post<ApiResponse<unknown>>(this.url('gst/hsn'),value);}
 otherGstEntries(request:PageRequest){return this.http.post<ApiResponse<OtherGstEntry[]>>(this.url('gst/other/list'),request);}
 createOtherGstEntry(value:{entryDate:string;entryType:string;party:string|null;gstin:string|null;taxable:number;gstPct:number;taxType:string;remarks:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('gst/other'),value);}
 reverseVoucher(id:number){return this.http.post<ApiResponse<unknown>>(this.url(`vouchers/${id}/reverse`),{});}
 workerPayroll(value:{searchValue:string;pageSize:number;pageNo:number;fromDate:string|null;toDate:string|null}){return this.http.post<ApiResponse<WorkerPayroll[]>>(this.url('workers/payroll'),value);}
}
