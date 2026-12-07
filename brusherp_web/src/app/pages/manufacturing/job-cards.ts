import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, ReactiveFormsModule } from '@angular/forms';
import { JobCard, ManufacturingService } from '../../core/services/manufacturing.service';

@Component({ selector: 'app-job-cards', standalone: true, imports: [DatePipe, DecimalPipe, ReactiveFormsModule], templateUrl: './job-cards.html', styleUrl: '../inventory/inventory-pages.scss' })
export class JobCardsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows: JobCard[] = []; error = ''; search = '';
 readonly form;
 constructor(private readonly api: ManufacturingService, fb: FormBuilder) { this.form = fb.nonNullable.group({ searchValue: [''] }); }
 ngOnInit(): void { this.load(); }
 load(): void { this.api.jobCards({ searchValue: this.search, pageSize: 200, pageNo: 1 }).subscribe({ next: r => this.rows = r.data ?? [], error: e => this.error = e?.error?.message ?? 'Could not load job cards.' }); }
 find(): void { this.search = this.form.controls.searchValue.value.trim(); this.load(); }
 print(): void { window.print(); }
}
