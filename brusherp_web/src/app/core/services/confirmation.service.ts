import { Injectable, signal } from '@angular/core';

export interface ConfirmationRequest {
  message: string;
  resolve: (confirmed: boolean) => void;
}

@Injectable({ providedIn: 'root' })
export class ConfirmationService {
  private readonly requestState = signal<ConfirmationRequest | null>(null);

  readonly request = this.requestState.asReadonly();

  confirm(message: string): Promise<boolean> {
    return new Promise(resolve => {
      this.requestState()?.resolve(false);
      this.requestState.set({ message, resolve });
    });
  }

  resolve(confirmed: boolean): void {
    const request = this.requestState();
    if (!request) return;
    this.requestState.set(null);
    request.resolve(confirmed);
  }
}
