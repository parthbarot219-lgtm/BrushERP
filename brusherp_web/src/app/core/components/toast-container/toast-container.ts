import { Component, inject, OnDestroy, OnInit } from '@angular/core';
import { ToastService } from '../../services/toast.service';

@Component({
  selector: 'app-toast-container',
  standalone: true,
  template: `
    <section class="toast-container" aria-label="Notifications">
      @for (toast of toasts.messages(); track toast.id) {
        <article class="toast-item" [class.leaving]="toast.leaving" [class]="'toast-item toast-' + toast.type"
                 [attr.role]="toast.type === 'error' ? 'alert' : 'status'" aria-live="polite">
          <span>{{ toast.message }}</span>
          <button type="button" aria-label="Dismiss notification" (click)="toasts.dismiss(toast.id)">×</button>
        </article>
      }
    </section>
  `,
  styles: [`
    .toast-container{position:fixed;z-index:2000;top:16px;right:16px;display:grid;gap:8px;width:min(380px,calc(100vw - 32px));pointer-events:none}
    .toast-item{display:flex;align-items:flex-start;justify-content:space-between;gap:12px;padding:10px 12px;background:var(--sf);color:var(--tx);border:1px solid var(--ln);border-left:4px solid var(--ok);border-radius:8px;box-shadow:0 10px 28px #17212e1a;pointer-events:auto;animation:toast-in .22s ease-out both}
    .toast-error{border-left-color:var(--bad)}.toast-warning{border-left-color:var(--ac)}.toast-info{border-left-color:var(--pr)}
    .toast-item.leaving{animation:toast-out .22s ease-in both}
    .toast-item button{flex:none;min-height:24px;padding:0 4px;border:0;background:transparent;color:var(--mu);font-size:20px;line-height:1}
    @keyframes toast-in{from{opacity:0;transform:translateX(16px)}to{opacity:1;transform:translateX(0)}}
    @keyframes toast-out{to{opacity:0;transform:translateX(16px)}}
    @media(max-width:700px){.toast-container{top:auto;right:auto;bottom:16px;left:50%;transform:translateX(-50%)}}
    @media(prefers-reduced-motion:reduce){.toast-item{animation:none}}
  `]
})
export class ToastContainer implements OnInit, OnDestroy {
  readonly toasts = inject(ToastService);
  private readonly lastMessages = new WeakMap<Element, string>();
  private observer?: MutationObserver;

  private readonly onSubmit = (event: Event): void => {
    const form = event.target;
    if (form instanceof HTMLFormElement && form.querySelector('.ng-invalid, [aria-invalid="true"]')) {
      this.toasts.showToast('Please fill required fields.', 'warning');
    }
  };

  ngOnInit(): void {
    this.observer = new MutationObserver(() => this.showPageErrors());
    this.observer.observe(document.body, { childList: true, characterData: true, subtree: true });
    document.addEventListener('submit', this.onSubmit, true);
  }

  ngOnDestroy(): void {
    this.observer?.disconnect();
    document.removeEventListener('submit', this.onSubmit, true);
  }

  private showPageErrors(): void {
    for (const element of document.querySelectorAll('.alert, .inv-alert.error, .error')) {
      const message = element.textContent?.replace(/\s+/g, ' ').trim() ?? '';
      if (!message) {
        this.lastMessages.set(element, '');
      } else if (this.lastMessages.get(element) !== message) {
        this.lastMessages.set(element, message);
        this.toasts.showToast(message, 'error');
      }
    }
  }
}
