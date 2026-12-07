import { Component, OnInit } from '@angular/core';
import { DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { BarcodeRegister, BarcodeScanLog, InventoryService } from '../../core/services/inventory.service';

@Component({
  selector:'app-barcode-management',
  standalone:true,
  imports:[DatePipe,ReactiveFormsModule],
  templateUrl:'./barcode-management.html',
  styleUrl:'./inventory-pages.scss'
})
export class BarcodeManagementPage implements OnInit {
  tab:'scan'|'register'='scan';
  logs:BarcodeScanLog[]=[];
  registers:BarcodeRegister[]=[];
  readonly form:FormGroup;
  readonly registerForm:FormGroup;
  error='';
  notice='';

  constructor(private readonly api:InventoryService,fb:FormBuilder){
    this.form=fb.nonNullable.group({scanDate:[this.today(),Validators.required],barcode:['',Validators.required],action:['Lookup',Validators.required],quantity:[1,[Validators.required,Validators.min(0)]],reference:['']});
    this.registerForm=fb.nonNullable.group({kind:['Box',Validators.required],item:['',Validators.required],barcode:['',Validators.required],remarks:['']});
  }

  ngOnInit():void{this.load();}

  load():void{
    const request={searchValue:'',pageSize:200,pageNo:1};
    this.api.barcodeScanLogs(request).subscribe({next:r=>this.logs=r.data??[],error:e=>this.error=e?.error?.message??'Could not load scan log.'});
    this.api.barcodeRegisters(request).subscribe({next:r=>this.registers=r.data??[],error:e=>this.error=e?.error?.message??'Could not load barcode register.'});
  }

  saveLog():void{
    if(this.form.invalid)return;
    const x=this.form.getRawValue();
    this.api.createBarcodeScanLog({scanDate:x.scanDate,productId:null,barcode:x.barcode,action:x.action,quantity:Number(x.quantity),reference:x.reference||null}).subscribe({next:r=>{this.notice=r.message;this.load();this.form.controls['barcode'].reset('');},error:e=>this.error=e?.error?.message??'Could not log barcode scan.'});
  }

  saveRegister():void{
    if(this.registerForm.invalid)return;
    const x=this.registerForm.getRawValue();
    this.api.createBarcodeRegister({kind:x.kind,item:x.item,barcode:x.barcode,remarks:x.remarks||null}).subscribe({next:r=>{this.notice=r.message;this.load();this.registerForm.reset({kind:x.kind,item:'',barcode:'',remarks:''});},error:e=>this.error=e?.error?.message??'Could not save barcode.'});
  }

  printLabel(row:BarcodeRegister):void{
    const popup=window.open('','_blank','width=600,height=400');
    if(!popup)return;
    popup.document.write(`<html><head><title>${row.item} Barcode Label</title><style>@media print{body{margin:0}}body{font-family:Arial;text-align:center;padding:18px}.label{border:1px dashed #333;padding:18px}.barcode{font-family:'Courier New';font-size:28px;letter-spacing:3px}.kind{font-size:12px;text-transform:uppercase}</style></head><body><div class="label"><div class="kind">${row.kind}</div><h2>${row.item}</h2><div class="barcode">${row.barcode}</div></div><script>window.onload=()=>window.print()<\\/script></body></html>`);
    popup.document.close();
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
