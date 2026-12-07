import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';
import { PageRequest } from './inventory.service';

export interface SalesQuotation { id:number; quotationDate:string; customerId:number; customerCode:string; customerName:string; productId:number; productCode:string; productName:string; quantity:number; rate:number; discountPercent:number; lineTotal:number; validUntil:string; status:string; remarks:string|null }
export interface SalesOrder { id:number; orderDate:string; customerId:number; customerCode:string; customerName:string; productId:number; productCode:string; productName:string; quoteId:number|null; quantity:number; rate:number; discountPercent:number; lineTotal:number; deliveryDate:string; invoicedQuantity:number; dispatchedQuantity:number; pendingInvoiceQuantity:number; pendingDispatchQuantity:number; availableQuantity:number; stockCheckQuantity:number; status:string; remarks:string|null }
export interface SalesInvoice { id:number; invoiceNumber:string; invoiceDate:string; salesOrderId:number; branchId:number; branchName:string; customerId:number; customerName:string; customerCode:string; productId:number; productCode:string; productName:string; unit:string; hsn:string|null; quantity:number; rate:number; discountPercent:number; subtotal:number; discountAmount:number; taxableValue:number; gstPercent:number; gstType:string; sellerState:string; customerState:string; cgstAmount:number; sgstAmount:number; igstAmount:number; totalTax:number; invoiceTotal:number; paidAmount:number; balanceAmount:number; paymentStatus:string; voucherNumbers:string|null; billingAddress:string|null; shippingAddress:string|null }
export interface SalesReceipt { id:number; receiptNumber:string; receiptDate:string; customerId:number; customerCode:string; customerName:string; paymentMode:string; amount:number; paymentAccountId:number|null; paymentAccountCode:string|null; receivableAccountId:number|null; receivableAccountCode:string|null; voucherNumber:string|null; reference:string|null; remarks:string|null; allocations:{salesInvoiceId:number;invoiceNumber:string;amount:number}[] }
export interface DeliveryChallan { id:number; challanNumber:string; challanDate:string; salesOrderId:number; salesInvoiceId:number; invoiceNumber:string; customerId:number; customerName:string; customerCode:string; productId:number; productCode:string; productName:string; quantity:number; transportName:string|null; lrNumber:string|null; vehicleNumber:string|null; parcelCount:number; weightKg:number; freightAmount:number; reservationMovementId:number; outwardMovementId:number; remarks:string|null }
export interface SalesReturn { id:number; creditNoteNumber:string; returnDate:string; deliveryChallanId:number; challanNumber:string; salesInvoiceId:number; invoiceNumber:string; customerId:number; customerCode:string; customerName:string; productId:number; productCode:string; productName:string; quantity:number; condition:string; reason:string; subtotal:number; discountAmount:number; taxableValue:number; cgstAmount:number; sgstAmount:number; igstAmount:number; creditAmount:number; movementId:number; remarks:string|null }
export interface DealerPrice { id:number; customerId:number; customerCode:string; customerName:string; productId:number; productCode:string; productName:string; rate:number; discountPercent:number; validFrom:string; validUntil:string; remarks:string|null; status:string; createdAt:string }
export interface PaymentFollowUp { id:number; customerId:number; customerCode:string; customerName:string; followUpDate:string; promisedDate:string; promisedAmount:number; outstandingBalance:number; note:string|null; status:string; createdAt:string }

@Injectable({providedIn:'root'})
export class SalesService {
 constructor(private readonly http:HttpClient){}
 private url(path:string):string{return `${APIURL}/Sales/${path}`;}
 quotations(request:PageRequest){return this.http.post<ApiResponse<SalesQuotation[]>>(this.url('quotations/list'),request);}
 createQuotation(value:{quotationDate:string;customerId:number;productId:number;quantity:number;rate:number;discountPercent:number;validUntil:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('quotations'),value);}
 quotationStatus(id:number,status:'Accepted'|'Rejected'|'Expired'){return this.http.put<ApiResponse<unknown>>(this.url('quotations/status'),{id,status});}
 orders(request:PageRequest){return this.http.post<ApiResponse<SalesOrder[]>>(this.url('orders/list'),request);}
 createOrder(value:{orderDate:string;customerId:number;productId:number;quantity:number;rate:number;discountPercent:number;deliveryDate:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('orders'),value);}
 convertQuotation(quoteId:number,deliveryDate:string){return this.http.post<ApiResponse<unknown>>(this.url('orders/from-quotation'),{quoteId,deliveryDate});}
 orderStatus(id:number,status:'Confirmed'|'Cancelled'){return this.http.put<ApiResponse<unknown>>(this.url('orders/status'),{id,status});}
 invoices(request:PageRequest){return this.http.post<ApiResponse<SalesInvoice[]>>(this.url('invoices/list'),request);}
 createInvoice(value:{invoiceDate:string;salesOrderId:number;branchId:number;quantity:number;receivableAccountId:number;salesAccountId:number;taxAccountId:number;billingAddress:string;shippingAddress:string}){return this.http.post<ApiResponse<unknown>>(this.url('invoices'),value);}
 receipts(request:PageRequest){return this.http.post<ApiResponse<SalesReceipt[]>>(this.url('receipts/list'),request);}
 createReceipt(value:{receiptDate:string;salesInvoiceId:number;paymentMode:string;amount:number;paymentAccountId:number;receivableAccountId:number;reference:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('receipts'),value);}
 deliveryChallans(request:PageRequest){return this.http.post<ApiResponse<DeliveryChallan[]>>(this.url('delivery-challans/list'),request);}
 createDeliveryChallan(value:{challanDate:string;salesOrderId:number;salesInvoiceId:number;quantity:number;transportName:string;lrNumber:string;vehicleNumber:string;parcelCount:number;weightKg:number;freightAmount:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('delivery-challans'),value);}
 salesReturns(request:PageRequest){return this.http.post<ApiResponse<SalesReturn[]>>(this.url('returns/list'),request);}
 createSalesReturn(value:{returnDate:string;deliveryChallanId:number;quantity:number;condition:string;reason:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('returns'),value);}
 dealerPrices(request:PageRequest){return this.http.post<ApiResponse<DealerPrice[]>>(this.url('dealer-prices/list'),request);}
 createDealerPrice(value:{customerId:number;productId:number;rate:number;discountPercent:number;validFrom:string;validUntil:string;remarks:string;status:string}){return this.http.post<ApiResponse<unknown>>(this.url('dealer-prices'),value);}
 updateDealerPrice(value:{id:number;rate:number;discountPercent:number;validFrom:string;validUntil:string;remarks:string;status:string}){return this.http.put<ApiResponse<unknown>>(this.url('dealer-prices'),value);}
 paymentFollowUps(request:PageRequest){return this.http.post<ApiResponse<PaymentFollowUp[]>>(this.url('payment-follow-ups/list'),request);}
 createPaymentFollowUp(value:{customerId:number;followUpDate:string;promisedDate:string;promisedAmount:number;note:string;status:string}){return this.http.post<ApiResponse<unknown>>(this.url('payment-follow-ups'),value);}
 updatePaymentFollowUp(value:{id:number;promisedDate:string;promisedAmount:number;note:string;status:string}){return this.http.put<ApiResponse<unknown>>(this.url('payment-follow-ups'),value);}
 posSale(value:{invoiceDate:string;branchId:number;customerId:number;productId:number;quantity:number;rate:number;discountPercent:number;barcode:string;paymentMode:string;paidAmount:number;paymentAccountId:number|null;receivableAccountId:number;salesAccountId:number;taxAccountId:number;reference:string;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('pos'),value);}
 resolvePrice(value:{customerId:number;productId:number;priceDate:string}){return this.http.post<ApiResponse<{customerId:number;productId:number;rate:number;source:string}>>(this.url('price/resolve'),value);}
}
