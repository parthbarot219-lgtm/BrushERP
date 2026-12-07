import { Injectable, signal } from '@angular/core';

export type ToastType = 'success' | 'error' | 'warning' | 'info';

export interface ToastMessage {
  id: number;
  message: string;
  type: ToastType;
  leaving: boolean;
}

@Injectable({ providedIn: 'root' })
export class ToastService {
  private readonly items = signal<ToastMessage[]>([]);
  private readonly expiryTimers = new Map<number, ReturnType<typeof setTimeout>>();
  private readonly removalTimers = new Map<number, ReturnType<typeof setTimeout>>();
  private nextId = 0;

  readonly messages = this.items.asReadonly();

  showToast(message: string, type: ToastType = 'success'): number {
    const id = ++this.nextId;
    this.items.update(items => [...items, { id, message, type, leaving: false }]);
    this.expiryTimers.set(id, setTimeout(() => this.dismiss(id), 3000));
    return id;
  }

  dismiss(id: number): void {
    const expiryTimer = this.expiryTimers.get(id);
    if (expiryTimer) clearTimeout(expiryTimer);
    this.expiryTimers.delete(id);

    const toast = this.items().find(item => item.id === id);
    if (!toast || toast.leaving) return;

    this.items.update(items => items.map(item => item.id === id ? { ...item, leaving: true } : item));
    this.removalTimers.set(id, setTimeout(() => {
      this.items.update(items => items.filter(item => item.id !== id));
      this.removalTimers.delete(id);
    }, 220));
  }
}
