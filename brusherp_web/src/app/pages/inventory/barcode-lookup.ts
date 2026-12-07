import { Component } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { InventoryService, FinishedMovement, StockRow } from '../../core/services/inventory.service';

@Component({ selector:'app-barcode-lookup',standalone:true,imports:[ReactiveFormsModule,DecimalPipe,DatePipe],templateUrl:'./barcode-lookup.html',styleUrl:'./inventory-pages.scss' })
export class BarcodeLookupPage {
  private readonly pageChangeDetection = registerPageChangeDetector();
  result?:StockRow;history:FinishedMovement[]=[];error='';
  readonly form:FormGroup;
  constructor(private readonly api:InventoryService,fb:FormBuilder){this.form=fb.nonNullable.group({barcode:['',Validators.required]});}
  lookup():void{
    if(this.form.invalid)return;
    const barcode=String(this.form.controls['barcode'].value??'').trim();
    this.result=undefined;this.history=[];this.error='';
    this.api.findBarcode(barcode).subscribe({next:r=>{
      this.result=r.data;
      this.api.createBarcodeScanLog({scanDate:this.today(),productId:r.data?.productId??null,barcode,action:'Lookup',quantity:1,reference:null}).subscribe();
      if(this.result)this.api.finishedGoodsMovements({searchValue:'',productId:this.result.productId,pageSize:10,pageNo:1}).subscribe({next:h=>this.history=h.data??[]});
    },error:e=>this.error=e?.error?.message??'Barcode lookup failed.'});
  }
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
