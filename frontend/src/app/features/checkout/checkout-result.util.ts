// Utilidad compartida para resolver a qué pantalla de resultado de checkout
// debe redirigirse según el parámetro `status` que devuelve Mercado Pago.
//
// Solo redirige cuando `status` está presente y es un valor conocido,
// para evitar bucles de redirección.

export type CheckoutResultRoute =
  | '/checkout/success'
  | '/checkout/pending'
  | '/checkout/failure';

export function resolveCheckoutRoute(status: string | null): CheckoutResultRoute | null {
  if (!status) return null; // sin status → no redirigir
  if (status === 'approved') return '/checkout/success';
  if (status === 'pending' || status === 'in_process') return '/checkout/pending';
  if (status === 'rejected' || status === 'cancelled') return '/checkout/failure';
  return null; // estado desconocido → no redirigir
}
