import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe,DecimalPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { MaterialIssue,MaterialIssueAdjustment,ManufacturingService,ProductionOrder } from '../../core/services/manufacturing.service';

@Component({selector:'app-material-issue',standalone:true,imports:[DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./material-issue.html',styleUrl:'../inventory/inventory-pages.scss'})
export class MaterialIssuePage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 orders:ProductionOrder[]=[];rows:MaterialIssue[]=[];adjustments:MaterialIssueAdjustment[]=[];selectedId=0;error='';notice='';adjusting?:MaterialIssue;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:ManufacturingService){this.form=fb.nonNullable.group({adjustmentDate:[this.today(),Validators.required],returnedQuantity:[0,[Validators.required,Validators.min(0)]],wastageQuantity:[0,[Validators.required,Validators.min(0)]],remarks:['']});}
 ngOnInit():void{this.api.productionOrders({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>{this.orders=(r.data??[]).filter(o=>['In Progress','Quality Checking','Completed'].includes(o.status));if(this.orders.length)this.select(this.orders[0].id);},error:e=>this.error=e?.error?.message??'Could not load production orders.'});}
 select(id:number):void{this.selectedId=id;this.rows=[];this.adjusting=undefined;if(!id)return;this.api.materialIssues(id).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load material issues.'});}
 record(row:MaterialIssue):void{this.adjusting=row;this.error='';this.adjustments=[];this.form.reset({adjustmentDate:this.today(),returnedQuantity:0,wastageQuantity:0,remarks:''});this.api.materialIssueAdjustments(row.id).subscribe({next:r=>this.adjustments=r.data??[],error:e=>this.error=e?.error?.message??'Could not load issue history.'});}
 get remaining():number{return this.adjusting?Math.max(0,this.adjusting.issuedQuantity-this.adjusting.returnedQuantity-this.adjusting.wastageQuantity):0;}
 save():void{if(!this.adjusting||this.form.invalid)return;const x=this.form.getRawValue(),returned=Number(x.returnedQuantity),wastage=Number(x.wastageQuantity);if(returned+wastage<=0){this.error='Enter a returned or wastage quantity.';return;}if(returned+wastage>this.remaining){this.error='Return plus wastage exceeds the unclassified issued quantity.';return;}this.api.createMaterialIssueAdjustment({materialIssueId:this.adjusting.id,adjustmentDate:x.adjustmentDate,returnedQuantity:returned,wastageQuantity:wastage,remarks:x.remarks}).subscribe({next:r=>{this.notice=r.message;const id=this.selectedId;this.adjusting=undefined;this.select(id);},error:e=>this.error=e?.error?.message??'Material issue adjustment failed.'});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
