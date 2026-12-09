import { Component } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { FormBuilder, FormControl, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService } from '../../core/security/auth.service';
import { BrandLogoComponent } from '../../core/components/brand-logo/brand-logo';

@Component({
  selector: 'app-login', standalone: true, imports: [ReactiveFormsModule, BrandLogoComponent],
  templateUrl: './login.html', styleUrl: './login.scss'
})
export class LoginPage {
  private readonly pageChangeDetection = registerPageChangeDetector();
  error = '';
  busy = false;
  readonly form: FormGroup<{ username: FormControl<string>; password: FormControl<string> }>;

  constructor(fb: FormBuilder, private readonly auth: AuthService, private readonly router: Router) {
    this.form = fb.nonNullable.group({ username: ['', Validators.required], password: ['', Validators.required] });
  }

  submit(): void {
    if (this.form.invalid || this.busy) return;
    this.busy = true; this.error = '';
    this.auth.login(this.form.controls.username.value, this.form.controls.password.value).subscribe({
      next: () => { this.busy = false; void this.router.navigateByUrl('/dashboard'); },
      error: error => { this.busy = false; this.error = error?.error?.message ?? 'Unable to sign in. Check the API and development credentials.'; }
    });
  }
}
