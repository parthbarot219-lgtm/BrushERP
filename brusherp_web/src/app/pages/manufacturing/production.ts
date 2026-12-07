import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe,DecimalPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { CoreMasterService,MasterRow } from '../../core/services/core-master.service';
import { BomLine,ManufacturingService,ProductionOrder } from '../../core/services/manufacturing.service';

@Component({selector:'app-production',standalone:true,imports:[ReactiveFormsModule,DatePipe,DecimalPipe],templateUrl:'./production.html',styleUrl:'../inventory/inventory-pages.scss'})
export class ProductionPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:ProductionOrder[]=[];products:MasterRow[]=[];workers:MasterRow[]=[];bomLines:BomLine[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:ManufacturingService,private readonly masters:CoreMasterService,private readonly confirmations:ConfirmationService){this.form=fb.nonNullable.group({orderDate:[this.today(),Validators.required],productId:[0,[Validators.required,Validators.min(1)]],size:[''],quantity:[1,[Validators.required,Validators.min(0.001)]],bomVersion:['',Validators.required],plannedStart:[this.today(),Validators.required],expectedCompletion:[this.today(),Validators.required],workerId:[''],remarks:['']});}
 ngOnInit():void{this.load();this.api.bomLines({searchValue:'',pageSize:500,pageNo:1}).subscribe({next:r=>this.bomLines=r.data??[],error:e=>this.error=e?.error?.message??'Could not load BOM versions.'});this.masters.list('finished-product',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.products=(r.data??[]).filter(p=>p['status']==='Active'),error:e=>this.error=e?.error?.message??'Could not load products.'});this.masters.list('worker',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.workers=(r.data??[]).filter(w=>w['status']==='Active'),error:e=>this.error=e?.error?.message??'Could not load workers.'});}
 load():void{this.api.productionOrders({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load production orders.'});}
 versions():string[]{const id=Number(this.form.controls['productId'].value);return [...new Set(this.bomLines.filter(b=>b.productId===id&&b.effectiveDate<=String(this.form.controls['plannedStart'].value)).map(b=>b.version))];}
 productChanged():void{const p=this.products.find(x=>Number(x['id'])===Number(this.form.controls['productId'].value));this.form.controls['size'].setValue(String(p?.['size']??''));const v=this.versions();this.form.controls['bomVersion'].setValue(v[0]??'');}
 dateChanged():void{const v=this.versions();if(!v.includes(String(this.form.controls['bomVersion'].value)))this.form.controls['bomVersion'].setValue(v[0]??'');}
 open():void{this.formOpen=true;this.error='';this.form.reset({orderDate:this.today(),productId:Number(this.products[0]?.['id']??0),size:'',quantity:1,bomVersion:'',plannedStart:this.today(),expectedCompletion:this.today(),workerId:'',remarks:''});this.productChanged();}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue();this.api.createProductionOrder({...x,productId:Number(x.productId),quantity:Number(x.quantity),workerId:x.workerId?Number(x.workerId):null}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Production order could not be saved.'});}
 changeStatus(row:ProductionOrder,status:'Approved'|'Cancelled'):void{this.api.productionOrderStatus(row.id,status).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Status update failed.'});}
  issueMaterials(row:ProductionOrder):void{void this.confirmations.confirm(`Issue the full BOM requirement for PO-${row.id}? This will post raw-material stock movements.`).then(confirmed=>{if(confirmed)this.api.postMaterialIssue(row.id,this.today()).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Material issue failed.'});});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
