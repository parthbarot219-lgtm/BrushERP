import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { SalesInvoice, SalesReceipt, SalesService } from '../../core/services/sales.service';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';

@Component({selector:'app-sales-receipts',standalone:true,imports:[CurrencyPipe,DatePipe,ReactiveFormsModule],templateUrl:'./receipts.html',styleUrl:'../inventory/inventory-pages.scss'})
export class SalesReceiptPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:SalesReceipt[]=[];invoices:SalesInvoice[]=[];accounts:MasterRow[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService){this.form=fb.nonNullable.group({receiptDate:[this.today(),Validators.required],salesInvoiceId:[0,[Validators.required,Validators.min(1)]],paymentMode:['Cash',Validators.required],amount:[0.01,[Validators.required,Validators.min(0.01)]],paymentAccountId:[0,[Validators.required,Validators.min(1)]],receivableAccountId:[0,[Validators.required,Validators.min(1)]],reference:[''],remarks:['']});}
 ngOnInit():void{this.load();}
 load():void{const req={searchValue:'',pageSize:200,pageNo:1,sortColumn:'Name',sortDirection:'ASC'};this.api.receipts(req).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load receipts.'});this.api.invoices(req).subscribe({next:r=>this.invoices=(r.data??[]).filter(i=>i.balanceAmount>0),error:e=>this.error=e?.error?.message??'Could not load outstanding invoices.'});this.masters.list('chart-of-account',req).subscribe({next:r=>{this.accounts=(r.data??[]).filter(a=>a['status']==='Active'&&!a['isDeleted']&&a['accountGroup']==='Assets');const payment=this.accounts.find(a=>/cash|bank/i.test(String(a['name'])))??this.accounts[0],recv=this.accounts.find(a=>/receiv|debtor/i.test(String(a['name']))&&Number(a['id'])!==Number(payment?.['id']))??this.accounts.find(a=>Number(a['id'])!==Number(payment?.['id']));this.form.patchValue({paymentAccountId:Number(payment?.['id']??0),receivableAccountId:Number(recv?.['id']??0)});},error:e=>this.error=e?.error?.message??'Could not load accounts.'});}
 open():void{this.formOpen=true;this.error='';const i=this.invoices[0],payment=this.paymentAccounts()[0],recv=this.receivableAccounts().find(a=>Number(a['id'])!==Number(payment?.['id']));this.form.reset({receiptDate:this.today(),salesInvoiceId:i?.id??0,paymentMode:'Cash',amount:Math.min(0.01,i?.balanceAmount??0.01),paymentAccountId:Number(payment?.['id']??0),receivableAccountId:Number(recv?.['id']??0),reference:'',remarks:''});}
 paymentAccounts():MasterRow[]{return this.accounts;}
 receivableAccounts():MasterRow[]{return this.accounts.filter(a=>Number(a['id'])!==Number(this.form.controls['paymentAccountId'].value));}
 selectedInvoice():SalesInvoice|undefined{return this.invoices.find(i=>i.id===Number(this.form.controls['salesInvoiceId'].value));}
 invoiceChanged():void{const i=this.selectedInvoice();if(i)this.form.controls['amount'].setValue(Math.min(Number(this.form.controls['amount'].value||0.01),i.balanceAmount));}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue(),i=this.selectedInvoice();if(!i||Number(x.amount)>i.balanceAmount){this.error='Receipt amount exceeds the invoice balance.';return;}if(Number(x.paymentAccountId)===Number(x.receivableAccountId)){this.error='Choose different payment and receivable accounts.';return;}this.api.createReceipt({receiptDate:x.receiptDate,salesInvoiceId:Number(x.salesInvoiceId),paymentMode:x.paymentMode,amount:Number(x.amount),paymentAccountId:Number(x.paymentAccountId),receivableAccountId:Number(x.receivableAccountId),reference:x.reference,remarks:x.remarks}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Receipt could not be saved.'});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
