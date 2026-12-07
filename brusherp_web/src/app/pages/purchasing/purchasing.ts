import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe,DecimalPipe,CurrencyPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { CoreMasterService,MasterRow } from '../../core/services/core-master.service';
import { RawMaterialService,RawMaterial } from '../../core/services/raw-material.service';
import { PurchaseOrder,PurchaseRequisition,PurchasingService } from '../../core/services/purchasing.service';

@Component({selector:'app-purchasing',standalone:true,imports:[ReactiveFormsModule,DecimalPipe,CurrencyPipe,DatePipe],templateUrl:'./purchasing.html',styleUrl:'../inventory/inventory-pages.scss'})
export class PurchasingPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  tab:'requisitions'|'orders'='requisitions'; requisitions:PurchaseRequisition[]=[];orders:PurchaseOrder[]=[];materials:RawMaterial[]=[];suppliers:MasterRow[]=[];
  error='';notice='';formOpen=false;converting?:PurchaseRequisition;search='';readonly todayText=this.today();
  readonly reqForm:FormGroup; readonly orderForm:FormGroup; readonly convertForm:FormGroup;
  constructor(fb:FormBuilder,private readonly api:PurchasingService,private readonly raw:RawMaterialService,private readonly masters:CoreMasterService,router:Router){
    this.reqForm=fb.nonNullable.group({requisitionDate:[this.todayText,Validators.required],materialId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],requiredBy:[''],requestedBy:['',[Validators.required,Validators.maxLength(120)]],remarks:['']});
    this.orderForm=fb.nonNullable.group({orderDate:[this.todayText,Validators.required],supplierId:[0,[Validators.required,Validators.min(1)]],materialId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],rate:[0,[Validators.required,Validators.min(0)]],expectedDate:[''],remarks:['']});
    this.convertForm=fb.nonNullable.group({supplierId:[0,[Validators.required,Validators.min(1)]],rate:[0,[Validators.required,Validators.min(0)]],expectedDate:['']});
    if(router.url==='/purchase'||router.url.startsWith('/purchase?'))this.tab='orders';
  }
  ngOnInit():void{this.load();this.raw.list({searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.materials=r.data??[],error:e=>this.error=e?.error?.message??'Could not load materials.'});this.masters.list('supplier',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.suppliers=(r.data??[]).filter(x=>x['status']==='Active'),error:e=>this.error=e?.error?.message??'Could not load suppliers.'});}
  load():void{const req={searchValue:this.search,pageSize:100,pageNo:1};this.api.requisitions(req).subscribe({next:r=>this.requisitions=r.data??[],error:e=>this.error=e?.error?.message??'Could not load requisitions.'});this.api.orders(req).subscribe({next:r=>this.orders=r.data??[],error:e=>this.error=e?.error?.message??'Could not load purchase orders.'});}
  setTab(tab:'requisitions'|'orders'):void{this.tab=tab;this.formOpen=false;this.converting=undefined;}
  openForm():void{this.error='';this.formOpen=true;if(this.tab==='requisitions')this.reqForm.reset({requisitionDate:this.todayText,materialId:this.materials[0]?.id??0,quantity:1,requiredBy:'',requestedBy:'',remarks:''});else this.orderForm.reset({orderDate:this.todayText,supplierId:Number(this.suppliers[0]?.['id']??0),materialId:this.materials[0]?.id??0,quantity:1,rate:0,expectedDate:'',remarks:''});}
  save():void{const f=this.tab==='requisitions'?this.reqForm:this.orderForm;if(f.invalid){f.markAllAsTouched();return;}const x=f.getRawValue();const request=this.tab==='requisitions'?this.api.createRequisition({...x,materialId:Number(x.materialId),requiredBy:x.requiredBy||null}):this.api.createOrder({...x,supplierId:Number(x.supplierId),materialId:Number(x.materialId),expectedDate:x.expectedDate||null});request.subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Could not save record.'});}
  statusRequisition(row:PurchaseRequisition,status:'Approved'|'Rejected'):void{this.api.requisitionStatus(row.id,status).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Status update failed.'});}
  beginConvert(row:PurchaseRequisition):void{this.converting=row;this.error='';this.convertForm.reset({supplierId:Number(this.suppliers[0]?.['id']??0),rate:0,expectedDate:''});}
  convert():void{if(!this.converting||this.convertForm.invalid)return;const x=this.convertForm.getRawValue();this.api.convertRequisition(this.converting.id,Number(x.supplierId),Number(x.rate),x.expectedDate||null).subscribe({next:r=>{this.notice=r.message;this.converting=undefined;this.load();},error:e=>this.error=e?.error?.message??'Could not convert requisition.'});}
  statusOrder(row:PurchaseOrder,status:'Approved'|'Cancelled'):void{this.api.orderStatus(row.id,status).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Status update failed.'});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
