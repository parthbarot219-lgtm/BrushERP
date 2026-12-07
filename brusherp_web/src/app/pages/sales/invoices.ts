import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { SalesInvoice, SalesOrder, SalesService } from '../../core/services/sales.service';

@Component({selector:'app-sales-invoices',standalone:true,imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./invoices.html',styleUrl:'../inventory/inventory-pages.scss'})
export class SalesInvoicePage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:SalesInvoice[]=[];orders:SalesOrder[]=[];branches:MasterRow[]=[];accounts:MasterRow[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService){this.form=fb.nonNullable.group({invoiceDate:[this.today(),Validators.required],salesOrderId:[0,[Validators.required,Validators.min(1)]],branchId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],receivableAccountId:[0,[Validators.required,Validators.min(1)]],salesAccountId:[0,[Validators.required,Validators.min(1)]],taxAccountId:[0,[Validators.required,Validators.min(1)]],billingAddress:[''],shippingAddress:['']});}
 ngOnInit():void{this.load();this.masters.list('company-branch',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.branches=(r.data??[]).filter(b=>b['status']==='Active'),error:e=>this.error=e?.error?.message??'Could not load branches.'});this.masters.list('chart-of-account',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.accounts=(r.data??[]).filter(a=>a['status']==='Active'&&!a['isDeleted']);this.setDefaultAccounts();},error:e=>this.error=e?.error?.message??'Could not load accounts.'});}
 receivableAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Assets');}
 salesAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Income');}
 taxAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Liabilities');}
 private setDefaultAccounts():void{this.form.patchValue({receivableAccountId:Number(this.receivableAccounts()[0]?.['id']??0),salesAccountId:Number(this.salesAccounts()[0]?.['id']??0),taxAccountId:Number(this.taxAccounts()[0]?.['id']??0)});}
 load():void{const req={searchValue:'',pageSize:200,pageNo:1};this.api.invoices(req).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load invoices.'});this.api.orders(req).subscribe({next:r=>this.orders=(r.data??[]).filter(o=>o.status==='Confirmed'&&o.pendingInvoiceQuantity>0),error:e=>this.error=e?.error?.message??'Could not load invoiceable orders.'});}
 open():void{this.formOpen=true;this.error='';const o=this.orders[0];this.form.reset({invoiceDate:this.today(),salesOrderId:o?.id??0,branchId:Number(this.branches[0]?.id??0),quantity:Math.min(1,o?.pendingInvoiceQuantity??1),receivableAccountId:Number(this.receivableAccounts()[0]?.['id']??0),salesAccountId:Number(this.salesAccounts()[0]?.['id']??0),taxAccountId:Number(this.taxAccounts()[0]?.['id']??0),billingAddress:'',shippingAddress:''});}
 selectedOrder():SalesOrder|undefined{return this.orders.find(o=>o.id===Number(this.form.controls['salesOrderId'].value));}
 orderChanged():void{const o=this.selectedOrder();if(o)this.form.controls['quantity'].setValue(Math.min(Number(this.form.controls['quantity'].value||1),o.pendingInvoiceQuantity));}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue(),o=this.selectedOrder();if(!o||Number(x.quantity)>o.pendingInvoiceQuantity){this.error='Invoice quantity exceeds this order’s remaining uninvoiced quantity.';return;}this.api.createInvoice({invoiceDate:x.invoiceDate,salesOrderId:Number(x.salesOrderId),branchId:Number(x.branchId),quantity:Number(x.quantity),receivableAccountId:Number(x.receivableAccountId),salesAccountId:Number(x.salesAccountId),taxAccountId:Number(x.taxAccountId),billingAddress:x.billingAddress,shippingAddress:x.shippingAddress}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Invoice could not be created.'});}
 print():void{window.print();}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
