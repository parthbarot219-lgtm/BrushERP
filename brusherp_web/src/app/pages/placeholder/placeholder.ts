import { Component } from '@angular/core';
import { ActivatedRoute, RouterLink } from '@angular/router';

@Component({ selector: 'app-placeholder', standalone: true, imports: [RouterLink], template: `
  <div class="page-heading"><div><span class="eyebrow">BRUSHERP WORKSPACE</span><h1>{{title}}</h1><p>This module is planned and is not connected to persisted workflows yet.</p></div></div>
  <section class="placeholder-card"><div class="placeholder-icon">◌</div><h2>{{title}} setup is pending</h2><p>The reference workflow is retained in the navigation. This screen will become available as its SQL Server tables, API operations and validation are implemented.</p><a routerLink="/dashboard">Return to dashboard →</a></section>
`, styles: [`.page-heading{margin:0 0 22px}.eyebrow{font-size:10px;letter-spacing:1.4px;color:#829096}.page-heading h1{font-size:26px;margin:6px 0}.page-heading p,.placeholder-card p{font-size:13px;color:#829096;line-height:1.7}.placeholder-card{background:white;border:1px solid #e6ecee;border-radius:12px;padding:32px;max-width:650px}.placeholder-icon{width:44px;height:44px;border-radius:13px;background:#eef4d9;color:#6b851f;display:grid;place-items:center;font-size:24px}.placeholder-card h2{font-size:18px;margin:18px 0 8px}.placeholder-card a{display:inline-block;color:#526a15;text-decoration:none;font-size:12px;margin-top:10px}`] })
export class PlaceholderPage {
  readonly title: string;
  constructor(route: ActivatedRoute) { this.title = route.snapshot.data['title'] as string; }
}
