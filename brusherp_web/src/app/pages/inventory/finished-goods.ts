import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { InventoryService, FinishedMovement, StockRow } from '../../core/services/inventory.service';

@Component({ selector:'app-finished-goods',standalone:true,imports:[ReactiveFormsModule,DecimalPipe,DatePipe],templateUrl:'./finished-goods.html',styleUrl:'./inventory-pages.scss' })
export class FinishedGoodsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  stock:StockRow[]=[];movements:FinishedMovement[]=[];error='';notice='';formOpen=false;search='';
  readonly movementTypes=['Reserve','Release Reservation','Outward','Sales Return','Damaged','Adjust +','Adjust -'];
  readonly form:FormGroup;
  constructor(private readonly api:InventoryService,fb:FormBuilder){this.form=fb.nonNullable.group({productId:[0,Validators.required],movementDate:[this.today(),Validators.required],movementType:['Adjust +' as string,Validators.required],quantity:[0,[Validators.required,Validators.min(0.001)]],condition:['NA',Validators.required],reference:[''],barcode:[''],remarks:['']});}
  ngOnInit():void{this.load();}
  load():void{this.api.finishedGoodsStock({searchValue:this.search,pageSize:200,pageNo:1}).subscribe({next:r=>{this.stock=r.data??[];this.loadMovements();},error:e=>this.error=e?.error?.message??'Could not load finished-goods stock.'});}
  loadMovements():void{this.api.finishedGoodsMovements({searchValue:this.search,pageSize:100,pageNo:1}).subscribe({next:r=>this.movements=r.data??[],error:e=>this.error=e?.error?.message??'Could not load finished-goods movements.'});}
  openForm():void{this.formOpen=true;this.error='';this.form.reset({productId:this.stock[0]?.productId??0,movementDate:this.today(),movementType:'Adjust +',quantity:0,condition:'NA',reference:'',barcode:'',remarks:''});}
  submit():void{if(this.form.invalid)return;const x=this.form.getRawValue();this.api.postFinishedGoodsMovement({...x,productId:Number(x.productId)}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Movement could not be posted.'});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
