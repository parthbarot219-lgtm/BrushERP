import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { finalize } from 'rxjs';
import { InventoryService, RawMovement, StockRow } from '../../core/services/inventory.service';

@Component({ selector: 'app-raw-material-stock', standalone: true, imports: [ReactiveFormsModule, DecimalPipe, CurrencyPipe, DatePipe], templateUrl: './raw-material-stock.html', styleUrl: './inventory-pages.scss' })
export class RawMaterialStockPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  stock: StockRow[]=[]; movements: RawMovement[]=[]; search=''; error=''; notice=''; loading=false; formOpen=false;
  readonly movementTypes=['Opening','Purchase Inward','Return from Production','Adjust +','Issue to Production','Adjust -','Damaged','Return to Supplier','Transfer'];
  readonly form:FormGroup;
  constructor(private readonly inventory:InventoryService,fb:FormBuilder){this.form=fb.nonNullable.group({ materialId:[0,Validators.required],movementDate:[this.today(),Validators.required],movementType:['Adjust +' as string,Validators.required],quantity:[0,[Validators.required,Validators.min(0.001)]],rate:[0,[Validators.min(0)]],reference:[''],fromLocation:[''],toLocation:[''],remarks:[''] });}
  ngOnInit():void{this.load();}
  load():void{
    this.loading=true;this.error='';
    this.inventory.rawStock({searchValue:this.search,pageSize:200,pageNo:1}).pipe(finalize(()=>this.loading=false)).subscribe({next:r=>{this.stock=r.data??[];this.loadMovements();},error:e=>{this.error=e?.error?.message??'Could not load raw-material stock.';}});
  }
  loadMovements():void{this.inventory.rawMovements({searchValue:this.search,pageSize:100,pageNo:1}).subscribe({next:r=>this.movements=r.data??[],error:e=>this.error=e?.error?.message??'Could not load movement history.'});}
  setSearch(value:string):void{this.search=value;this.load();}
  openForm():void{this.formOpen=true;this.error='';this.form.reset({materialId:this.stock[0]?.materialId??0,movementDate:this.today(),movementType:'Adjust +',quantity:0,rate:0,reference:'',fromLocation:'',toLocation:'',remarks:''});}
  submit():void{
    if(this.form.invalid)return;const value=this.form.getRawValue();
    this.inventory.postRawMovement({...value,materialId:Number(value.materialId)}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Movement could not be posted.'});
  }
  get totalUnits():number{return this.stock.reduce((sum,r)=>sum+r.onHandQuantity,0);}
  get lowStockCount():number{return this.stock.filter(r=>r.onHandQuantity<r.minimumStock).length;}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
