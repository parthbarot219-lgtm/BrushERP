import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { DeliveryChallan, SalesInvoice, SalesOrder, SalesService } from '../../core/services/sales.service';

@Component({selector:'app-delivery-challans',standalone:true,imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./dispatch.html',styleUrl:'../inventory/inventory-pages.scss'})
export class DeliveryChallanPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:DeliveryChallan[]=[];orders:SalesOrder[]=[];invoices:SalesInvoice[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:SalesService){this.form=fb.nonNullable.group({challanDate:[this.today(),Validators.required],salesOrderId:[0,[Validators.required,Validators.min(1)]],salesInvoiceId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],transportName:[''],lrNumber:[''],vehicleNumber:[''],parcelCount:[1,[Validators.required,Validators.min(1)]],weightKg:[0,[Validators.required,Validators.min(0)]],freightAmount:[0,[Validators.required,Validators.min(0)]],remarks:['']});}
 ngOnInit():void{this.load();}
 load():void{const req={searchValue:'',pageSize:200,pageNo:1};this.api.deliveryChallans(req).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load delivery challans.'});this.api.orders(req).subscribe({next:r=>this.orders=(r.data??[]).filter(o=>o.status==='Confirmed'&&o.pendingDispatchQuantity>0),error:e=>this.error=e?.error?.message??'Could not load confirmed orders.'});this.api.invoices(req).subscribe({next:r=>this.invoices=r.data??[],error:e=>this.error=e?.error?.message??'Could not load sales invoices.'});}
 dispatchableOrders():SalesOrder[]{return this.orders.filter(o=>this.invoicesFor(o.id).length>0);}
 invoicesForSelection():SalesInvoice[]{return this.invoicesFor(Number(this.form.controls['salesOrderId'].value));}
 open():void{this.formOpen=true;this.error='';const o=this.dispatchableOrders()[0];const invoice=this.invoicesFor(o?.id??0)[0];this.form.reset({challanDate:this.today(),salesOrderId:o?.id??0,salesInvoiceId:invoice?.id??0,quantity:Math.min(1,this.invoiceRemaining(invoice)),transportName:'',lrNumber:'',vehicleNumber:'',parcelCount:1,weightKg:0,freightAmount:0,remarks:''});}
 invoicesFor(orderId:number):SalesInvoice[]{return this.invoices.filter(i=>i.salesOrderId===orderId&&this.invoiceRemaining(i)>0);}
 invoiceRemaining(i:SalesInvoice|undefined):number{return i?Math.max(0,i.quantity-this.rows.filter(d=>d.salesInvoiceId===i.id).reduce((sum,d)=>sum+d.quantity,0)):0;}
 selectedInvoice():SalesInvoice|undefined{return this.invoices.find(i=>i.id===Number(this.form.controls['salesInvoiceId'].value));}
 orderChanged():void{const invoice=this.invoicesFor(Number(this.form.controls['salesOrderId'].value))[0];this.form.controls['salesInvoiceId'].setValue(invoice?.id??0);this.form.controls['quantity'].setValue(Math.min(Number(this.form.controls['quantity'].value||1),this.invoiceRemaining(invoice)));}
 invoiceChanged():void{const i=this.selectedInvoice();if(i)this.form.controls['quantity'].setValue(Math.min(Number(this.form.controls['quantity'].value||1),this.invoiceRemaining(i)));}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue(),invoice=this.selectedInvoice(),order=Number(x.salesOrderId);if(!invoice||invoice.salesOrderId!==order||Number(x.quantity)>this.invoiceRemaining(invoice)){this.error='Dispatch quantity exceeds the selected invoice’s unshipped quantity.';return;}this.api.createDeliveryChallan({challanDate:x.challanDate,salesOrderId:order,salesInvoiceId:invoice.id,quantity:Number(x.quantity),transportName:x.transportName,lrNumber:x.lrNumber,vehicleNumber:x.vehicleNumber,parcelCount:Number(x.parcelCount),weightKg:Number(x.weightKg),freightAmount:Number(x.freightAmount),remarks:x.remarks}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Dispatch could not be posted.'});}
 print():void{window.print();}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
