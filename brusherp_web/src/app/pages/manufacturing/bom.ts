import { Component,OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe,DecimalPipe } from '@angular/common';
import { FormBuilder,FormGroup,ReactiveFormsModule,Validators } from '@angular/forms';
import { CoreMasterService,MasterRow } from '../../core/services/core-master.service';
import { RawMaterial,RawMaterialService } from '../../core/services/raw-material.service';
import { BomLine,ManufacturingService } from '../../core/services/manufacturing.service';

@Component({selector:'app-bom',standalone:true,imports:[ReactiveFormsModule,DatePipe,DecimalPipe],templateUrl:'./bom.html',styleUrl:'../inventory/inventory-pages.scss'})
export class BomPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:BomLine[]=[];products:MasterRow[]=[];materials:RawMaterial[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:ManufacturingService,private readonly masters:CoreMasterService,private readonly raw:RawMaterialService){this.form=fb.nonNullable.group({productId:[0,[Validators.required,Validators.min(1)]],version:['v1',Validators.required],materialId:[0,[Validators.required,Validators.min(1)]],quantityPerPiece:[0.001,[Validators.required,Validators.min(0.000001)]],wastagePercent:[0,[Validators.required,Validators.min(0),Validators.max(100)]],labourPerPiece:[0,[Validators.required,Validators.min(0)]],effectiveDate:[this.today(),Validators.required]});}
 ngOnInit():void{this.load();this.masters.list('finished-product',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.products=(r.data??[]).filter(x=>x['status']==='Active'),error:e=>this.error=e?.error?.message??'Could not load products.'});this.raw.list({searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>this.materials=(r.data??[]).filter(x=>x.status==='Active'),error:e=>this.error=e?.error?.message??'Could not load materials.'});}
 load():void{this.api.bomLines({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load BOM lines.'});}
 open():void{this.formOpen=true;this.error='';this.form.reset({productId:Number(this.products[0]?.['id']??0),version:'v1',materialId:this.materials[0]?.id??0,quantityPerPiece:0.001,wastagePercent:0,labourPerPiece:0,effectiveDate:this.today()});}
 save():void{if(this.form.invalid)return;const x=this.form.getRawValue();this.api.createBomLine({...x,productId:Number(x.productId),materialId:Number(x.materialId),quantityPerPiece:Number(x.quantityPerPiece),wastagePercent:Number(x.wastagePercent),labourPerPiece:Number(x.labourPerPiece)}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'BOM line could not be saved.'});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
