package ecommerce.features.order.service;

import ecommerce.features.order.domain.Order;
import ecommerce.features.order.domain.OrderStatus;
import ecommerce.features.order.dto.OrderResponse;
import ecommerce.features.order.dto.UpdateOrderStatusRequest;
import ecommerce.features.order.mapper.OrderMapper;
import ecommerce.features.order.repository.OrderRepository;
import ecommerce.features.payment.infrastructure.mercadopago.MercadoPagoPreferenceService;
import ecommerce.features.payment.repository.PaymentRepository;
import ecommerce.features.products.repository.ProductRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@DisplayName("OrderService (transiciones de estado)")
class OrderServiceTest {

    private static final Long CUSTOMER_ID = 10L;

    @Mock
    private OrderRepository orderRepository;

    @Mock
    private ProductRepository productRepository;

    @Mock
    private OrderMapper orderMapper;

    @Mock
    private PaymentRepository paymentRepository;

    @Mock
    private MercadoPagoPreferenceService mercadoPagoPreferenceService;

    @InjectMocks
    private OrderService orderService;

    private Order order(OrderStatus status) {
        return Order.builder()
                .id(1L)
                .orderNumber("ORD-TEST")
                .status(status)
                .customerId(CUSTOMER_ID)
                .totalAmount(BigDecimal.valueOf(100))
                .build();
    }

    private void stubSaveAndMapper(Order order, OrderStatus resultingStatus) {
        // resolvePaymentStatus consulta el último pago de la orden
        when(paymentRepository.findLatestByOrderId(any())).thenReturn(List.of());
        when(orderRepository.save(order)).thenReturn(order);
        String paymentStatus = switch (resultingStatus) {
            case PAID, PROCESSING, DELIVERED -> "APPROVED";
            case CANCELLED -> "REJECTED";
            case PENDING_PAYMENT -> "PENDING";
        };
        when(orderMapper.toResponse(order, null, paymentStatus)).thenReturn(null);
    }

    @Nested
    @DisplayName("updateOrderStatus")
    class UpdateOrderStatus {

        @Test
        @DisplayName("acepta una transición válida (PAID -> PROCESSING)")
        void validTransition_isApplied() {
            Order order = order(OrderStatus.PAID);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));
            stubSaveAndMapper(order, OrderStatus.PROCESSING);

            orderService.updateOrderStatus(1L, new UpdateOrderStatusRequest(OrderStatus.PROCESSING));

            assertThat(order.getStatus()).isEqualTo(OrderStatus.PROCESSING);
            verify(orderRepository).save(order);
        }

        @Test
        @DisplayName("rechaza saltar de PENDING_PAYMENT a DELIVERED")
        void invalidJumpFromPendingToDelivered_isRejected() {
            Order order = order(OrderStatus.PENDING_PAYMENT);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));

            assertThatThrownBy(() ->
                    orderService.updateOrderStatus(1L, new UpdateOrderStatusRequest(OrderStatus.DELIVERED)))
                    .isInstanceOf(IllegalStateException.class)
                    .hasMessageContaining("Transición inválida");

            verify(orderRepository, never()).save(any());
        }

        @Test
        @DisplayName("rechaza volver hacia atrás (DELIVERED -> PENDING_PAYMENT)")
        void backwardsTransition_isRejected() {
            Order order = order(OrderStatus.DELIVERED);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));

            assertThatThrownBy(() ->
                    orderService.updateOrderStatus(1L, new UpdateOrderStatusRequest(OrderStatus.PENDING_PAYMENT)))
                    .isInstanceOf(IllegalStateException.class);

            verify(orderRepository, never()).save(any());
        }

        @Test
        @DisplayName("rechaza asignar PAID manualmente")
        void manualPaid_isRejected() {
            Order order = order(OrderStatus.PENDING_PAYMENT);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));

            assertThatThrownBy(() ->
                    orderService.updateOrderStatus(1L, new UpdateOrderStatusRequest(OrderStatus.PAID)))
                    .isInstanceOf(IllegalStateException.class)
                    .hasMessageContaining("automáticamente");

            verify(orderRepository, never()).save(any());
        }
    }

    @Nested
    @DisplayName("cancelOrder")
    class CancelOrder {

        @Test
        @DisplayName("el dueño cancela una orden pendiente de pago")
        void ownerCancelsPendingOrder() {
            Order order = order(OrderStatus.PENDING_PAYMENT);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));
            stubSaveAndMapper(order, OrderStatus.CANCELLED);

            orderService.cancelOrder(1L, CUSTOMER_ID, false);

            assertThat(order.getStatus()).isEqualTo(OrderStatus.CANCELLED);
            verify(orderRepository).save(order);
        }

        @Test
        @DisplayName("un admin puede cancelar aunque no sea el dueño")
        void adminCancelsAnyPendingOrder() {
            Order order = order(OrderStatus.PENDING_PAYMENT);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));
            stubSaveAndMapper(order, OrderStatus.CANCELLED);

            orderService.cancelOrder(1L, 999L, true);

            assertThat(order.getStatus()).isEqualTo(OrderStatus.CANCELLED);
        }

        @Test
        @DisplayName("un usuario que no es dueño ni admin recibe AccessDeniedException")
        void nonOwnerNonAdmin_isForbidden() {
            Order order = order(OrderStatus.PENDING_PAYMENT);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));

            assertThatThrownBy(() -> orderService.cancelOrder(1L, 999L, false))
                    .isInstanceOf(AccessDeniedException.class);

            verify(orderRepository, never()).save(any());
        }

        @Test
        @DisplayName("no se puede cancelar una orden que ya no está pendiente")
        void cancelNonPending_isRejected() {
            Order order = order(OrderStatus.DELIVERED);
            when(orderRepository.findById(1L)).thenReturn(Optional.of(order));

            assertThatThrownBy(() -> orderService.cancelOrder(1L, CUSTOMER_ID, false))
                    .isInstanceOf(IllegalStateException.class)
                    .hasMessageContaining("pendiente de pago");

            verify(orderRepository, never()).save(any());
        }
    }

    @Nested
    @DisplayName("OrderStatus.canTransitionTo")
    class CanTransitionTo {

        @Test
        @DisplayName("respeta la máquina de estados completa")
        void stateMachine() {
            assertThat(OrderStatus.PENDING_PAYMENT.canTransitionTo(OrderStatus.PAID)).isTrue();
            assertThat(OrderStatus.PENDING_PAYMENT.canTransitionTo(OrderStatus.CANCELLED)).isTrue();
            assertThat(OrderStatus.PENDING_PAYMENT.canTransitionTo(OrderStatus.DELIVERED)).isFalse();

            assertThat(OrderStatus.PAID.canTransitionTo(OrderStatus.PROCESSING)).isTrue();
            assertThat(OrderStatus.PAID.canTransitionTo(OrderStatus.CANCELLED)).isTrue();
            assertThat(OrderStatus.PAID.canTransitionTo(OrderStatus.PAID)).isFalse();

            assertThat(OrderStatus.PROCESSING.canTransitionTo(OrderStatus.DELIVERED)).isTrue();
            assertThat(OrderStatus.PROCESSING.canTransitionTo(OrderStatus.CANCELLED)).isTrue();

            assertThat(OrderStatus.DELIVERED.canTransitionTo(OrderStatus.CANCELLED)).isFalse();
            assertThat(OrderStatus.CANCELLED.canTransitionTo(OrderStatus.PAID)).isFalse();
            assertThat(OrderStatus.CANCELLED.canTransitionTo(null)).isFalse();
        }
    }
}
