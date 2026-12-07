import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe,DatePipe,DecimalPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { PurchaseInvoice,PurchaseOrder,PurchaseReturn,PurchasingService } from '../../core/services/purchasing.service';

@Component({selector:'app-purchase-return',standalone:true,imports:[ReactiveFormsModule,CurrencyPipe,DatePipe,DecimalPipe],templateUrl:'./purchase-return.html',styleUrl:'../inventory/inventory-pages.scss'})
export class PurchaseReturnPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  orders:PurchaseOrder[]=[];invoices:PurchaseInvoice[]=[];rows:PurchaseReturn[]=[];error='';notice='';formOpen=false;readonly reasons=['Quality','Damaged','Wrong item','Excess'];readonly form:FormGroup;
  constructor(fb:FormBuilder,private readonly api:PurchasingService){this.form=fb.nonNullable.group({returnDate:[this.today(),Validators.required],purchaseOrderId:[0,[Validators.required,Validators.min(1)]],purchaseInvoiceId:[''],quantity:[0,[Validators.required,Validators.min(0.001)]],reason:['Quality',Validators.required],remarks:['']});}
  ngOnInit():void{this.load();const p={searchValue:'',pageSize:200,pageNo:1};this.api.orders(p).subscribe({next:r=>this.orders=(r.data??[]).filter(o=>o.status==='Approved'&&o.acceptedQuantity>o.returnedQuantity),error:e=>this.error=e?.error?.message??'Could not load approved orders.'});this.api.invoices(p).subscribe({next:r=>this.invoices=r.data??[],error:e=>this.error=e?.error?.message??'Could not load invoices.'});}
  load():void{this.api.returns({searchValue:'',pageSize:100,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load purchase returns.'});}
  filteredInvoices():PurchaseInvoice[]{const orderId=Number(this.form.controls['purchaseOrderId'].value);return this.invoices.filter(i=>i.purchaseOrderId===orderId&&i.billedQuantity>0);}
  changeOrder():void{this.form.controls['purchaseInvoiceId'].setValue('');}
  open():void{this.formOpen=true;this.error='';this.form.reset({returnDate:this.today(),purchaseOrderId:this.orders[0]?.id??0,purchaseInvoiceId:'',quantity:0,reason:'Quality',remarks:''});}
  save():void{if(this.form.invalid)return;const x=this.form.getRawValue();this.api.createReturn({...x,purchaseOrderId:Number(x.purchaseOrderId),purchaseInvoiceId:x.purchaseInvoiceId?Number(x.purchaseInvoiceId):null,quantity:Number(x.quantity)}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();this.api.orders({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:q=>this.orders=(q.data??[]).filter(o=>o.status==='Approved'&&o.acceptedQuantity>o.returnedQuantity)});},error:e=>this.error=e?.error?.message??'Return could not be saved.'});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
