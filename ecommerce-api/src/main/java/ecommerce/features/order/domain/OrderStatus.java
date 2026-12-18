package ecommerce.features.order.domain;

public enum OrderStatus {
    PENDING_PAYMENT,
    PAID,
    PROCESSING,
    DELIVERED,
    CANCELLED;

    /**
     * Máquina de estados del pedido.
     * PAID se asigna automáticamente al aprobarse el pago (nunca por admin).
     * DELIVERED y CANCELLED son terminales.
     */
    public boolean canTransitionTo(OrderStatus target) {
        if (target == null) {
            return false;
        }
        return switch (this) {
            case PENDING_PAYMENT -> target == PAID || target == CANCELLED;
            case PAID -> target == PROCESSING || target == CANCELLED;
            case PROCESSING -> target == DELIVERED || target == CANCELLED;
            case DELIVERED, CANCELLED -> false;
        };
    }
}
