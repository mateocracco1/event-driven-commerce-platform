import { Component, inject, OnInit, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { timeout } from 'rxjs';
import { OrderService } from '../../services/order.service';
import { Order } from '../../core/models/order.model';
import { MatCardModule } from '@angular/material/card';
import { MatExpansionModule } from '@angular/material/expansion';
import { MatChipsModule } from '@angular/material/chips';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatDividerModule } from '@angular/material/divider';
import { MatButtonModule } from '@angular/material/button';

@Component({
  selector: 'app-my-orders',
  standalone: true,
  imports: [
    CommonModule,
    MatCardModule,
    MatExpansionModule,
    MatChipsModule,
    MatIconModule,
    MatProgressSpinnerModule,
    MatDividerModule,
    MatButtonModule
  ],
  templateUrl: './my-orders.html',
  styleUrl: './my-orders.scss'
})
export class MyOrdersComponent implements OnInit {
  orderService = inject(OrderService);
  
  orders = signal<Order[]>([]);
  loading = signal(true);
  error = signal('');

  ngOnInit(): void {
    this.loadOrders();
  }

  loadOrders() {
    this.loading.set(true);
    this.error.set('');
    this.orderService.getMyOrders().pipe(
      timeout({ each: 15000 })
    ).subscribe({
      next: (data) => {
        // Sort orders by date descending
        this.orders.set(data.sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime()));
        this.loading.set(false);
      },
      error: (err) => {
        console.error('Error cargando órdenes:', err);
        if (err?.name === 'TimeoutError') {
          this.error.set('El servidor tardó demasiado en responder. Reintentá.');
        } else if (err?.status === 401) {
          this.error.set('Tu sesión expiró. Iniciá sesión nuevamente.');
        } else {
          this.error.set('No se pudieron cargar las órdenes.');
        }
        this.loading.set(false);
      }
    });
  }

  getStatusColor(status: string): string {
    switch (status) {
      case 'PENDING_PAYMENT': return 'accent';
      case 'PAID': return 'primary';
      case 'DELIVERED': return 'primary';
      case 'CANCELLED': return 'warn';
      default: return '';
    }
  }

  getStatusLabel(status: string): string {
    switch (status) {
      case 'PENDING_PAYMENT': return 'Pendiente de Pago';
      case 'PAID': return 'Pagado';
      case 'DELIVERED': return 'Entregado';
      case 'CANCELLED': return 'Cancelado';
      default: return status;
    }
  }
}
