import { ChangeDetectorRef, DestroyRef, Injectable, inject } from '@angular/core';

@Injectable({ providedIn: 'root' })
export class PageChangeDetectionService {
  private readonly detectors = new Set<ChangeDetectorRef>();

  register(detector: ChangeDetectorRef, destroyRef: DestroyRef): void {
    this.detectors.add(detector);
    destroyRef.onDestroy(() => this.detectors.delete(detector));
  }

  markPagesForCheck(): void {
    for (const detector of this.detectors) detector.markForCheck();
  }
}

export function registerPageChangeDetector(): void {
  const detector = inject(ChangeDetectorRef);
  inject(PageChangeDetectionService).register(detector, inject(DestroyRef));
}
