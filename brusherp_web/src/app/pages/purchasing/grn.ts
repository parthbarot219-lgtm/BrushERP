import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe,DecimalPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { PurchaseGRN,PurchaseOrder,PurchasingService } from '../../core/services/purchasing.service';

@Component({selector:'app-purchase-grn',standalone:true,imports:[ReactiveFormsModule,DatePipe,DecimalPipe],templateUrl:'./grn.html',styleUrl:'../inventory/inventory-pages.scss'})
export class PurchaseGRNPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  orders:PurchaseOrder[]=[];rows:PurchaseGRN[]=[];formOpen=false;error='';notice='';readonly form:FormGroup;
  constructor(fb:FormBuilder,private readonly api:PurchasingService){this.form=fb.nonNullable.group({receiptDate:[this.today(),Validators.required],purchaseOrderId:[0,[Validators.required,Validators.min(1)]],receivedQuantity:[0,[Validators.required,Validators.min(0.001)]],acceptedQuantity:[0,[Validators.required,Validators.min(0)]],challanNumber:[''],remarks:['']});}
  ngOnInit():void{this.load();this.api.orders({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.orders=(r.data??[]).filter(x=>x.status==='Approved'&&x.receivedQuantity<x.quantity),error:e=>this.error=e?.error?.message??'Could not load approved orders.'});}
  load():void{this.api.grns({searchValue:'',pageSize:100,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load goods receipts.'});}
  open():void{this.formOpen=true;this.error='';this.form.reset({receiptDate:this.today(),purchaseOrderId:this.orders[0]?.id??0,receivedQuantity:0,acceptedQuantity:0,challanNumber:'',remarks:''});}
  save():void{if(this.form.invalid)return;const x=this.form.getRawValue();this.api.createGrn({...x,purchaseOrderId:Number(x.purchaseOrderId),receivedQuantity:Number(x.receivedQuantity),acceptedQuantity:Number(x.acceptedQuantity)}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();this.api.orders({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:q=>this.orders=(q.data??[]).filter(o=>o.status==='Approved'&&o.receivedQuantity<o.quantity)});},error:e=>this.error=e?.error?.message??'Goods receipt could not be saved.'});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
