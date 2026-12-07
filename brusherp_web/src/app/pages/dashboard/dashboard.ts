import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { RouterLink } from '@angular/router';
import { finalize } from 'rxjs';
import { RawMaterialService } from '../../core/services/raw-material.service';

@Component({ selector: 'app-dashboard', standalone: true, imports: [RouterLink], templateUrl: './dashboard.html', styleUrl: './dashboard.scss' })
export class DashboardPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rawMaterials = 0; inactiveMaterials = 0; lowStock = 0; loading = true;
  constructor(private readonly materials: RawMaterialService) {}
  ngOnInit(): void {
    this.materials.list({ searchValue: '', sortColumn: 'Name', sortDirection: 'ASC', pageSize: 200, pageNo: 1 }).pipe(finalize(() => { this.loading = false; })).subscribe({
      next: response => { const rows = response.data ?? []; this.rawMaterials = response.totalRecord; this.inactiveMaterials = rows.filter(row => row.status === 'Inactive').length; this.lowStock = rows.filter(row => row.openingStock < row.minimumStock).length; },
      error: () => {}
    });
  }
}
