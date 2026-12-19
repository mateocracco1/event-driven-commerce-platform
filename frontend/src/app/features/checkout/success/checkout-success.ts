import { Component, OnInit, inject } from '@angular/core';
import { Router, RouterModule, ActivatedRoute } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { CommonModule } from '@angular/common';
import { CartService } from '../../../services/cart.service';
import { resolveCheckoutRoute } from '../checkout-result.util';

@Component({
  selector: 'app-checkout-success',
  standalone: true,
  imports: [CommonModule, RouterModule, MatCardModule, MatButtonModule, MatIconModule],
  templateUrl: './checkout-success.html',
  styleUrl: './checkout-success.scss',
})
export class CheckoutSuccessComponent implements OnInit {
  private router = inject(Router);
  private route = inject(ActivatedRoute);
  private cartService = inject(CartService);

  orderId: string | null = null;
  paymentId: string | null = null;

  ngOnInit(): void {
    // Mercado Pago devuelve query params: ?payment_id=xxx&external_reference=xxx&status=xxx
    const qp = this.route.snapshot.queryParamMap;
    this.paymentId = qp.get('payment_id');
    this.orderId = qp.get('external_reference') ?? qp.get('merchant_order_id');

    // Si MP nos mandó un status que no corresponde a esta pantalla, redirigimos
    // preservando los query params para no perder payment_id ni external_reference.
    const target = resolveCheckoutRoute(qp.get('status'));
    if (target && target !== '/checkout/success') {
      this.router.navigate([target], { queryParamsHandling: 'preserve' });
      return;
    }

    // Vaciar el carrito al llegar aquí
    this.cartService.clearCart();

  }

  goToMyOrders(): void {
    this.router.navigate(['/my-orders']);
  }

  goToHome(): void {
    this.router.navigate(['/home']);
  }
}
