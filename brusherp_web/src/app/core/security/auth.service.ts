import { Injectable, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Router } from '@angular/router';
import { tap } from 'rxjs';
import { APIEndPoint } from '../consts/api-consts';

interface LoginResponse { token: string; expiresAt: string; user: { username: string; role: string } }

@Injectable({ providedIn: 'root' })
export class AuthService {
  readonly signedIn = signal(!!localStorage.getItem('brusherp-token'));

  constructor(private readonly http: HttpClient, private readonly router: Router) {}

  login(username: string, password: string) {
    return this.http.post<LoginResponse>(APIEndPoint.auth.login, { username, password }).pipe(
      tap(result => {
        localStorage.setItem('brusherp-token', result.token);
        localStorage.setItem('brusherp-user', JSON.stringify(result.user));
        this.signedIn.set(true);
      })
    );
  }

  logout(): void {
    localStorage.removeItem('brusherp-token');
    localStorage.removeItem('brusherp-user');
    this.signedIn.set(false);
    void this.router.navigateByUrl('/login');
  }

  get token(): string | null { return localStorage.getItem('brusherp-token'); }
}
