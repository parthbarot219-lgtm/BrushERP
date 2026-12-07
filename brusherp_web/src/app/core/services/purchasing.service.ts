import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';
import { PageRequest } from './inventory.service';

export interface PurchaseRequisition { id:number; requisitionDate:string; materialId:number; materialCode:string; materialName:string; unit:string; quantity:number; requiredBy:string|null; requestedBy:string; status:'Open'|'Approved'|'Converted'|'Rejected'; remarks:string|null }
export interface PurchaseOrder { id:number; orderDate:string; supplierId:number; supplierName:string; materialId:number; materialCode:string; materialName:string; unit:string; requisitionId:number|null; quantity:number; rate:number; expectedDate:string|null; status:'Draft'|'Approved'|'Cancelled'; receivedQuantity:number; acceptedQuantity:number; returnedQuantity:number; billedQuantity:number; remarks:string|null }
export interface PurchaseGRN { id:number; receiptDate:string; purchaseOrderId:number; receivedQuantity:number; acceptedQuantity:number; qualityResult:string; challanNumber:string|null; remarks:string|null; movementId:number|null; supplierName:string; materialName:string; materialCode:string; unit:string }
export interface PurchaseInvoice { id:number; purchaseOrderId:number; invoiceNumber:string; invoiceDate:string; billedQuantity:number; rate:number; gstPercent:number; taxableAmount:number; taxAmount:number; totalAmount:number; dueDate:string|null; supplierId:number; supplierName:string; paidAmount:number; balance:number; paymentStatus:string; voucherNumbers:string|null }
export interface SupplierPayment { id:number; paymentDate:string; supplierId:number; supplierName:string; purchaseInvoiceId:number|null; invoiceNumber:string|null; mode:string; amount:number; paymentAccountId:number|null; paymentAccountCode:string|null; payableAccountId:number|null; payableAccountCode:string|null; voucherNumber:string|null; reference:string|null; remarks:string|null }
export interface PurchaseReturn { id:number; returnDate:string; purchaseOrderId:number; purchaseInvoiceId:number|null; quantity:number; reason:string; taxableAmount:number; taxAmount:number; debitAmount:number; remarks:string|null; movementId:number|null; supplierName:string; materialName:string; materialCode:string; unit:string; invoiceNumber:string|null }
export interface PurchaseRequisitionInput { requisitionDate:string; materialId:number; quantity:number; requiredBy:string|null; requestedBy:string; remarks:string }
export interface PurchaseOrderInput { orderDate:string; supplierId:number; materialId:number; quantity:number; rate:number; expectedDate:string|null; remarks:string }

@Injectable({providedIn:'root'})
export class PurchasingService {
  constructor(private readonly http:HttpClient){}
  private url(path:string):string{return `${APIURL}/Purchasing/${path}`;}
  requisitions(request:PageRequest){return this.http.post<ApiResponse<PurchaseRequisition[]>>(this.url('requisitions/list'),request);}
  createRequisition(value:PurchaseRequisitionInput){return this.http.post<ApiResponse<unknown>>(this.url('requisitions'),value);}
  requisitionStatus(id:number,status:'Approved'|'Rejected'){return this.http.put<ApiResponse<unknown>>(this.url('requisitions/status'),{id,status});}
  convertRequisition(id:number,supplierId:number,rate:number,expectedDate:string|null){return this.http.post<ApiResponse<unknown>>(this.url('requisitions/convert'),{id,supplierId,rate,expectedDate});}
  orders(request:PageRequest){return this.http.post<ApiResponse<PurchaseOrder[]>>(this.url('orders/list'),request);}
  createOrder(value:PurchaseOrderInput){return this.http.post<ApiResponse<unknown>>(this.url('orders'),value);}
  orderStatus(id:number,status:'Approved'|'Cancelled'){return this.http.put<ApiResponse<unknown>>(this.url('orders/status'),{id,status});}
  grns(request:PageRequest){return this.http.post<ApiResponse<PurchaseGRN[]>>(this.url('grn/list'),request);}
  createGrn(value:{receiptDate:string;purchaseOrderId:number;receivedQuantity:number;acceptedQuantity:number;challanNumber:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('grn'),value);}
  invoices(request:PageRequest){return this.http.post<ApiResponse<PurchaseInvoice[]>>(this.url('invoices/list'),request);}
  createInvoice(value:{purchaseOrderId:number;invoiceNumber:string;invoiceDate:string;billedQuantity:number;rate:number;gstPercent:number;inventoryAccountId:number;inputTaxAccountId:number;payableAccountId:number;dueDate:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('invoices'),value);}
  supplierPayments(request:PageRequest){return this.http.post<ApiResponse<SupplierPayment[]>>(this.url('supplier-payments/list'),request);}
  createSupplierPayment(value:{paymentDate:string;supplierId:number;purchaseInvoiceId:number|null;mode:string;amount:number;paymentAccountId:number;payableAccountId:number;reference:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('supplier-payments'),value);}
  returns(request:PageRequest){return this.http.post<ApiResponse<PurchaseReturn[]>>(this.url('returns/list'),request);}
  createReturn(value:{returnDate:string;purchaseOrderId:number;purchaseInvoiceId:number|null;quantity:number;reason:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('returns'),value);}
}
