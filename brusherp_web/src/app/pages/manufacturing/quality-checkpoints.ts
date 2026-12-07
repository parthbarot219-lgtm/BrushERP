import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { ManufacturingService, QualityCheckpoint, QualityInspection } from '../../core/services/manufacturing.service';

@Component({
  selector:'app-quality-checkpoints',
  standalone:true,
  imports:[DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./quality-checkpoints.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class QualityCheckpointsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  inspections:QualityInspection[]=[];
  selectedInspection:QualityInspection|null=null;
  checkpoints:QualityCheckpoint[]=[];
  formOpen=false;
  error='';
  notice='';
  readonly form:FormGroup;

  readonly checkpointNames=[
    'Brush bristle quality','Bristle fixing','Handle quality','Ferrule fitting','Glue quality',
    'Finishing','Size verification','Packaging quality','Roller fabric quality','Roller frame quality'
  ];

  constructor(fb:FormBuilder,private readonly api:ManufacturingService){
    this.form=fb.nonNullable.group({
      checkpointName:['Brush bristle quality',Validators.required],
      result:['Passed',Validators.required],
      defectQuantity:[0,[Validators.required,Validators.min(0)]],
      remarks:['',[Validators.maxLength(500)]]
    });
  }

  ngOnInit():void{this.load();}

  load():void{
    this.api.qualityInspections({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.inspections=r.data??[],
      error:e=>this.error=e?.error?.message??'Could not load quality inspections.'
    });
  }

  selectInspection(inspection:QualityInspection):void{
    this.selectedInspection=inspection;
    this.error='';
    this.loadCheckpoints();
  }

  openAdd():void{
    if(!this.selectedInspection)return;
    this.error='';
    this.form.reset({checkpointName:this.checkpointNames[0],result:'Passed',defectQuantity:0,remarks:''});
    this.formOpen=true;
  }

  loadCheckpoints():void{
    if(!this.selectedInspection)return;
    this.api.qualityCheckpoints(this.selectedInspection.id).subscribe({
      next:r=>this.checkpoints=r.data??[],
      error:e=>this.error=e?.error?.message??'Could not load checkpoints.'
    });
  }

  save():void{
    if(!this.selectedInspection||this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    if((x.result==='Passed'&&Number(x.defectQuantity)!==0)||(x.result!=='Passed'&&Number(x.defectQuantity)<=0)){
      this.error='Passed checkpoints require zero defects; Failed and Rework Required checkpoints require a positive defect quantity.';
      return;
    }
    this.api.createQualityCheckpoint({
      qualityInspectionId:this.selectedInspection.id,
      checkpointName:x.checkpointName,result:x.result,
      defectQuantity:Number(x.defectQuantity),remarks:x.remarks
    }).subscribe({
      next:r=>{this.notice=r.message;this.formOpen=false;this.loadCheckpoints();this.load();},
      error:e=>this.error=e?.error?.message??'Checkpoint could not be saved.'
    });
  }
}
