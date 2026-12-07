import { Component, inject } from '@angular/core';
import { ConfirmationService } from '../../services/confirmation.service';

@Component({
  selector: 'app-confirmation-dialog',
  standalone: true,
  template: `
    @if (confirmation.request(); as request) {
      <div class="confirmation-backdrop" (click)="confirmation.resolve(false)">
        <section class="confirmation-dialog" role="alertdialog" aria-modal="true"
                 aria-labelledby="confirmation-message" (click)="$event.stopPropagation()">
          <h2>Confirm action</h2>
          <p id="confirmation-message">{{ request.message }}</p>
          <footer>
            <button type="button" class="secondary" (click)="confirmation.resolve(false)">Cancel</button>
            <button type="button" class="primary" (click)="confirmation.resolve(true)">Confirm</button>
          </footer>
        </section>
      </div>
    }
  `,
  styles: [`
    .confirmation-backdrop{position:fixed;inset:0;z-index:1900;display:grid;place-items:center;padding:16px;background:#10161eb3}
    .confirmation-dialog{width:min(440px,100%);padding:16px;background:var(--sf);color:var(--tx);border:1px solid var(--ln);border-radius:12px;box-shadow:0 24px 70px #0004}
    .confirmation-dialog h2{margin:0 0 8px;font-size:18px}.confirmation-dialog p{margin:0;color:var(--mu)}
    .confirmation-dialog footer{display:flex;justify-content:flex-end;gap:8px;margin-top:18px}
    .confirmation-dialog button{min-height:38px;padding:7px 12px;border:1px solid var(--ln);border-radius:6px;background:var(--sf);color:var(--tx)}
    .confirmation-dialog button.primary{background:var(--pr);border-color:var(--pr);color:var(--on)}
  `]
})
export class ConfirmationDialog {
  readonly confirmation = inject(ConfirmationService);
}
