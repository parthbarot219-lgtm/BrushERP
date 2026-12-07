import { Component } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { ConfirmationDialog } from './core/components/confirmation-dialog/confirmation-dialog';
import { ToastContainer } from './core/components/toast-container/toast-container';
@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, ToastContainer, ConfirmationDialog],
  template: '<router-outlet /><app-toast-container /><app-confirmation-dialog />'
})
export class App {}
