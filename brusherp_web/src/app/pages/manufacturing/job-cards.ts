import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { finalize } from 'rxjs';
import { JobCard, JobCardOptions, ManufacturingService } from '../../core/services/manufacturing.service';
import { HasPermissionDirective } from '../../core/directives/has-permission.directive';

@Component({ selector: 'app-job-cards', standalone: true, imports: [DatePipe, DecimalPipe, ReactiveFormsModule, HasPermissionDirective], templateUrl: './job-cards.html', styleUrl: '../inventory/inventory-pages.scss' })
export class JobCardsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows: JobCard[] = []; error = ''; notice = ''; search = ''; manualOpen = false; saving = false; options?: JobCardOptions;
 readonly form;
 readonly manualForm;
 constructor(private readonly api: ManufacturingService, fb: FormBuilder) {
   this.form = fb.nonNullable.group({ searchValue: [''] });
   const today = this.today();
   this.manualForm = fb.group({
     orderDate: [today, Validators.required], productId: [null as number | null, Validators.required],
     size: [''], quantity: [1, [Validators.required, Validators.min(0.001)]], bomVersion: ['', Validators.required],
     plannedStart: [today, Validators.required], expectedCompletion: [today, Validators.required],
     workerId: [null as number | null], remarks: ['']
   });
 }
 ngOnInit(): void { this.load(); this.loadOptions(); }
 load(): void { this.api.jobCards({ searchValue: this.search, pageSize: 200, pageNo: 1 }).subscribe({ next: r => this.rows = r.data ?? [], error: e => this.error = e?.error?.message ?? 'Could not load job cards.' }); }
 loadOptions(): void { this.api.jobCardOptions().subscribe({ next: r => this.options = r.data, error: e => this.error = e?.error?.message ?? 'Could not load manual job card options.' }); }
 openManual(): void {
   this.manualOpen = true; this.error = ''; this.notice = ''; this.loadOptions();
   const today = this.today();
   this.manualForm.reset({ orderDate: today, productId: null, size: '', quantity: 1, bomVersion: '', plannedStart: today, expectedCompletion: today, workerId: null, remarks: '' });
 }
 closeManual(): void { this.manualOpen = false; }
 productChanged(): void {
   const product = this.options?.products.find(item => item.id === Number(this.manualForm.controls.productId.value));
   this.manualForm.controls.size.setValue(product?.size ?? '');
   this.manualForm.controls.bomVersion.setValue('');
 }
 get eligibleBomVersions(): string[] {
   const productId = Number(this.manualForm.controls.productId.value);
   const plannedStart = this.manualForm.controls.plannedStart.value;
   if (!productId || !plannedStart || !this.options) return [];
   return [...new Set(this.options.bomVersions
     .filter(item => item.productId === productId && item.effectiveDate <= plannedStart)
     .map(item => item.version))];
 }
 saveManual(): void {
   if (this.manualForm.invalid || this.saving) { this.manualForm.markAllAsTouched(); return; }
   this.saving = true; this.error = '';
   const value = this.manualForm.getRawValue();
   this.api.createManualJobCard({
     orderDate: value.orderDate!, productId: Number(value.productId), size: value.size || null,
     quantity: Number(value.quantity), bomVersion: value.bomVersion!, plannedStart: value.plannedStart!,
     expectedCompletion: value.expectedCompletion!, workerId: value.workerId ? Number(value.workerId) : null,
     remarks: value.remarks || null
   }).pipe(finalize(() => this.saving = false)).subscribe({
     next: result => {
       if (result.errorCode) { this.error = result.message; return; }
       this.notice = result.returnId ? `Manual job card JC-${result.returnId} created.` : result.message;
       this.manualOpen = false; this.load();
     },
     error: err => this.error = err?.error?.message ?? 'Could not create the manual job card.'
   });
 }
 find(): void { this.search = this.form.controls.searchValue.value.trim(); this.load(); }
 print(): void { window.print(); }
 private today(): string {
   const date = new Date();
   return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
 }
}
