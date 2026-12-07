import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { InventoryService, PhysicalVerification, StockRow } from '../../core/services/inventory.service';

@Component({ selector:'app-physical-verification',standalone:true,imports:[ReactiveFormsModule,DecimalPipe,DatePipe],templateUrl:'./physical-verification.html',styleUrl:'./inventory-pages.scss' })
export class PhysicalVerificationPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  stock:StockRow[]=[];rows:PhysicalVerification[]=[];error='';notice='';formOpen=false;selectedId?:number;search='';
  readonly form:FormGroup;
  constructor(private readonly api:InventoryService,private readonly confirmations:ConfirmationService,fb:FormBuilder){this.form=fb.nonNullable.group({verificationDate:[this.today(),Validators.required],materialId:[0,Validators.required],countedQuantity:[0,[Validators.required,Validators.min(0)]],remarks:['']});}
  ngOnInit():void{this.loadStock();this.load();}
  loadStock():void{this.api.rawStock({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>{this.stock=r.data??[];if(this.stock.length&&this.form.controls['materialId'].value===0)this.form.controls['materialId'].setValue(this.stock[0].materialId??0);},error:e=>this.error=e?.error?.message??'Could not load material list.'});}
  load():void{this.api.verifications({searchValue:this.search,pageSize:100,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load physical verifications.'});}
  openNew():void{this.selectedId=undefined;this.formOpen=true;this.error='';this.form.reset({verificationDate:this.today(),materialId:this.stock[0]?.materialId??0,countedQuantity:0,remarks:''});}
  edit(row:PhysicalVerification):void{if(row.isPosted)return;this.selectedId=row.id;this.formOpen=true;this.error='';this.form.patchValue({verificationDate:row.verificationDate.slice(0,10),materialId:row.materialId,countedQuantity:row.countedQuantity,remarks:row.remarks??''});}
  close():void{this.formOpen=false;this.selectedId=undefined;}
  save():void{if(this.form.invalid)return;const x=this.form.getRawValue();const data={...x,materialId:Number(x.materialId)};const req=this.selectedId?this.api.updateVerification(this.selectedId,data):this.api.createVerification(data);req.subscribe({next:r=>{this.notice=r.message;this.close();this.load();},error:e=>this.error=e?.error?.message??'Verification could not be saved.'});}
  post(row:PhysicalVerification):void{void this.confirmations.confirm(`Post counted stock for ${row.materialName}? Posting creates an immutable stock adjustment.`).then(confirmed=>{if(confirmed)this.api.postVerification(row.id).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Verification could not be posted.'});});}
  remove(row:PhysicalVerification):void{if(row.isPosted)return;void this.confirmations.confirm('Delete this verification draft?').then(confirmed=>{if(confirmed)this.api.deleteVerification(row.id).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Draft could not be deleted.'});});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
