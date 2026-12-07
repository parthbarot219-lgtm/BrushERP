import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { InventoryService, StockRow } from '../../core/services/inventory.service';
import { SalesOrder, SalesQuotation, SalesService } from '../../core/services/sales.service';

type SalesTab='quotation'|'order';
@Component({selector:'app-sales',standalone:true,imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./sales.html',styleUrl:'../inventory/inventory-pages.scss'})
export class SalesPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 tab:SalesTab='quotation';quotations:SalesQuotation[]=[];orders:SalesOrder[]=[];customers:MasterRow[]=[];products:MasterRow[]=[];stocks:StockRow[]=[];error='';notice='';formOpen=false;conversionOpen=false;selectedQuote:SalesQuotation|null=null;readonly form:FormGroup;readonly conversionForm:FormGroup;
 constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService,private readonly inventory:InventoryService,private readonly confirmations:ConfirmationService,router:Router){this.tab=router.url.startsWith('/sales-order')?'order':'quotation';this.form=fb.nonNullable.group({quotationDate:[this.today(),Validators.required],orderDate:[this.today(),Validators.required],customerId:[0,[Validators.required,Validators.min(1)]],productId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],rate:[0,[Validators.required,Validators.min(0)]],discountPercent:[0,[Validators.required,Validators.min(0),Validators.max(100)]],validUntil:[this.today(),Validators.required],deliveryDate:[this.today(),Validators.required],remarks:['']});this.conversionForm=fb.nonNullable.group({deliveryDate:[this.today(),Validators.required]});}
 ngOnInit():void{this.load();this.masters.list('dealer-customer',{searchValue:'',sortColumn:'BusinessName',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.customers=(r.data??[]).filter(x=>x['status']==='Active')});this.masters.list('finished-product',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.products=(r.data??[]).filter(x=>x['status']==='Active')});this.inventory.finishedGoodsStock({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.stocks=r.data??[]});}
 load():void{const req={searchValue:'',pageSize:200,pageNo:1};this.api.quotations(req).subscribe({next:r=>this.quotations=r.data??[],error:e=>this.error=e?.error?.message??'Could not load quotations.'});this.api.orders(req).subscribe({next:r=>this.orders=r.data??[],error:e=>this.error=e?.error?.message??'Could not load sales orders.'});}
 setTab(tab:SalesTab):void{this.tab=tab;this.formOpen=false;this.error='';}
 open():void{this.formOpen=true;this.error='';this.form.reset({quotationDate:this.today(),orderDate:this.today(),customerId:Number(this.customers[0]?.id??0),productId:Number(this.products[0]?.id??0),quantity:1,rate:0,discountPercent:0,validUntil:this.today(),deliveryDate:this.today(),remarks:''});}
 resolvePrice():void{
  const customerId=Number(this.form.controls['customerId'].value);
  const productId=Number(this.form.controls['productId'].value);
  if(!customerId||!productId)return;
  const priceDate=this.tab==='quotation'?String(this.form.controls['quotationDate'].value):String(this.form.controls['orderDate'].value);
  this.api.resolvePrice({customerId,productId,priceDate}).subscribe({next:r=>{if(r.data?.rate!=null)this.form.controls['rate'].setValue(r.data.rate);},error:e=>this.error=e?.error?.message??'Could not resolve dealer price.'});
 }
 stockFor(productId:unknown):number{return this.stocks.find(s=>s.productId===Number(productId))?.availableQuantity??0;}
 canAccept(q:SalesQuotation):boolean{return q.status==='Open'&&q.validUntil>=this.today();}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue();const customerId=Number(x.customerId),productId=Number(x.productId),quantity=Number(x.quantity),rate=Number(x.rate),discountPercent=Number(x.discountPercent);const request=this.tab==='quotation'?this.api.createQuotation({quotationDate:x.quotationDate,customerId,productId,quantity,rate,discountPercent,validUntil:x.validUntil,remarks:x.remarks}):this.api.createOrder({orderDate:x.orderDate,customerId,productId,quantity,rate,discountPercent,deliveryDate:x.deliveryDate,remarks:x.remarks});request.subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Sales record could not be saved.'});}
 quotationStatus(q:SalesQuotation,status:'Accepted'|'Rejected'|'Expired'):void{this.api.quotationStatus(q.id,status).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Quotation status update failed.'});}
 openConversion(q:SalesQuotation):void{this.selectedQuote=q;this.conversionForm.reset({deliveryDate:this.today()});this.conversionOpen=true;this.error='';}
 convert():void{if(!this.selectedQuote||this.conversionForm.invalid)return;this.api.convertQuotation(this.selectedQuote.id,this.conversionForm.controls['deliveryDate'].value).subscribe({next:r=>{this.notice=r.message;this.conversionOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Quotation conversion failed.'});}
 orderStatus(o:SalesOrder,status:'Confirmed'|'Cancelled'):void{if(status==='Confirmed'){void this.confirmations.confirm(`Confirm SO-${o.id} and reserve ${o.quantity} units? Available stock: ${o.availableQuantity}.`).then(confirmed=>{if(confirmed)this.updateOrderStatus(o,status);});return;}this.updateOrderStatus(o,status);}
 private updateOrderStatus(o:SalesOrder,status:'Confirmed'|'Cancelled'):void{this.api.orderStatus(o.id,status).subscribe({next:r=>{this.notice=r.message;this.load();this.inventory.finishedGoodsStock({searchValue:'',pageSize:200,pageNo:1}).subscribe(x=>this.stocks=x.data??[]);},error:e=>this.error=e?.error?.message??'Sales order status update failed.'});}
 today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
