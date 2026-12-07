import { Component, OnInit } from '@angular/core';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { FinanceService,GstRegistration,GstRateRow,HsnRow,OtherGstEntry } from '../../core/services/finance.service';

@Component({
  selector:'app-gst-maintenance',
  standalone:true,
  imports:[DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./gst-maintenance.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class GstMaintenancePage implements OnInit {
  tab:'registration'|'rates'|'hsn'|'other'='registration';
  registrations:GstRegistration[]=[];rates:GstRateRow[]=[];hsn:HsnRow[]=[];other:OtherGstEntry[]=[];
  readonly registrationForm:FormGroup;readonly rateForm:FormGroup;readonly hsnForm:FormGroup;readonly otherForm:FormGroup;
  error='';notice='';

  constructor(private readonly api:FinanceService,fb:FormBuilder){
    this.registrationForm=fb.nonNullable.group({gstin:['',[Validators.required,Validators.maxLength(30)]],legalName:['',[Validators.required,Validators.maxLength(160)]],tradeName:[''],state:['',Validators.required],registrationType:['Regular',Validators.required],registrationDate:[this.today(),Validators.required],filingFrequency:['Monthly',Validators.required],address:[''],status:['Active',Validators.required]});
    this.rateForm=fb.nonNullable.group({rate:[0,[Validators.required,Validators.min(0),Validators.max(100)]],description:['',Validators.required],status:['Active',Validators.required]});
    this.hsnForm=fb.nonNullable.group({hsn:['',Validators.required],description:['',Validators.required],gstRate:[0,[Validators.required,Validators.min(0),Validators.max(100)]],uqc:['PCS',Validators.required]});
    this.otherForm=fb.nonNullable.group({entryDate:[this.today(),Validators.required],entryType:['Output',Validators.required],party:[''],gstin:[''],taxable:[0,[Validators.required,Validators.min(0)]],gstPct:[0,[Validators.required,Validators.min(0),Validators.max(100)]],taxType:['CGST+SGST',Validators.required],remarks:['']});
  }

  ngOnInit():void{this.load();}
  load():void{const r={searchValue:'',pageSize:200,pageNo:1};this.api.gstRegistrations(r).subscribe({next:v=>this.registrations=v.data??[],error:e=>this.error=e?.error?.message??'Could not load GST registrations.'});this.api.gstRates(r).subscribe({next:v=>this.rates=v.data??[],error:e=>this.error=e?.error?.message??'Could not load GST rates.'});this.api.hsnMasters(r).subscribe({next:v=>this.hsn=v.data??[],error:e=>this.error=e?.error?.message??'Could not load HSN masters.'});this.api.otherGstEntries(r).subscribe({next:v=>this.other=v.data??[],error:e=>this.error=e?.error?.message??'Could not load other GST entries.'});}
  saveRegistration():void{if(this.registrationForm.invalid)return;const x=this.registrationForm.getRawValue();this.api.createGstRegistration({...x,tradeName:x.tradeName||null,address:x.address||null}).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Could not save GST registration.'});}
  saveRate():void{if(this.rateForm.invalid)return;const x=this.rateForm.getRawValue();this.api.createGstRate({rate:Number(x.rate),description:x.description,status:x.status}).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Could not save GST rate.'});}
  saveHsn():void{if(this.hsnForm.invalid)return;const x=this.hsnForm.getRawValue();this.api.createHsnMaster({hsn:x.hsn,description:x.description,gstRate:Number(x.gstRate),uqc:x.uqc}).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Could not save HSN master.'});}
  saveOther():void{if(this.otherForm.invalid)return;const x=this.otherForm.getRawValue();this.api.createOtherGstEntry({entryDate:x.entryDate,entryType:x.entryType,party:x.party||null,gstin:x.gstin||null,taxable:Number(x.taxable),gstPct:Number(x.gstPct),taxType:x.taxType,remarks:x.remarks||null}).subscribe({next:r=>{this.notice=r.message;this.load();},error:e=>this.error=e?.error?.message??'Could not save other GST entry.'});}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
