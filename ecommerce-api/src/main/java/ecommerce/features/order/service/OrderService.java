package ecommerce.features.order.service;

import ecommerce.core.domain.Product;
import ecommerce.features.order.OrderSpecification;
import ecommerce.features.order.domain.Order;
import ecommerce.features.order.domain.OrderItem;
import ecommerce.features.order.domain.OrderStatus;
import ecommerce.features.order.dto.CheckoutRequest;
import ecommerce.features.order.dto.OrderItemRequest;
import ecommerce.features.order.dto.OrderResponse;
import ecommerce.features.order.mapper.OrderMapper;
import ecommerce.features.order.repository.OrderRepository;
import ecommerce.features.payment.domain.Payment;
import ecommerce.features.payment.domain.PaymentStatus;
import ecommerce.features.payment.infrastructure.mercadopago.MercadoPagoPreferenceService;
import ecommerce.features.payment.repository.PaymentRepository;
import ecommerce.features.products.repository.ProductRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.UUID;
import java.util.List;

@Service
@RequiredArgsConstructor
public class OrderService {

    private final OrderRepository orderRepository;
    private final ProductRepository productRepository;
    private final OrderMapper orderMapper;
    private final PaymentRepository paymentRepository;

    private final MercadoPagoPreferenceService mercadoPagoPreferenceService;
    private final PlatformTransactionManager transactionManager;

    public OrderResponse checkout(Long customerId, CheckoutRequest request) {
        // 1. Crear y persistir la orden en una transacción corta (libera la conexión de BD).
        //    Así no se retiene ninguna conexión durante la llamada externa a Mercado Pago.
        Order savedOrder = new TransactionTemplate(transactionManager)
                .execute(status -> createAndSaveOrder(customerId, request));

        // 2. Llamada externa a Mercado Pago FUERA de transacción (no retiene conexión de BD).
        String paymentUrl = mercadoPagoPreferenceService.createPaymentPreference(savedOrder);

        // 3. Re-cargar y mapear en una transacción de solo lectura (lazy-load de customer/items).
        TransactionTemplate readOnlyTx = new TransactionTemplate(transactionManager);
        readOnlyTx.setReadOnly(true);
        return readOnlyTx.execute(status -> {
            Order fresh = orderRepository.findById(savedOrder.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Orden no encontrada con ID: " + savedOrder.getId()));
            return orderMapper.toResponse(fresh, paymentUrl, resolvePaymentStatus(fresh));
        });
    }

    private Order createAndSaveOrder(Long customerId, CheckoutRequest request) {
        Order order = Order.builder()
                .orderNumber(generateOrderNumber())
                .status(OrderStatus.PENDING_PAYMENT)
                .customerId(customerId)
                .totalAmount(BigDecimal.ZERO)
                .build();

        BigDecimal total = BigDecimal.ZERO;

        for (OrderItemRequest itemRequest : request.items()) {
            // 1. Validar existencia del producto
            Product product = productRepository.findById(itemRequest.productId())
                    .orElseThrow(() -> new IllegalArgumentException("Producto no encontrado con ID: " + itemRequest.productId()));

            // 2. Validar stock disponible
            if (product.getStock() < itemRequest.quantity()) {
                throw new IllegalStateException("Stock insuficiente para el producto: " + product.getName()
                        + ". Disponible: " + product.getStock() + ", Solicitado: " + itemRequest.quantity());
            }

            // 3. Snapshot de precios y cálculo de subtotal
            BigDecimal unitPrice = product.getPrice();
            BigDecimal subtotal = unitPrice.multiply(BigDecimal.valueOf(itemRequest.quantity()));

            OrderItem orderItem = OrderItem.builder()
                    .productId(product.getId())
                    .productName(product.getName())
                    .quantity(itemRequest.quantity())
                    .unitPrice(unitPrice)
                    .subtotal(subtotal)
                    .build();

            // 4. Agregar a la orden (el helper se encarga de setOrder)
            order.addItem(orderItem);
            total = total.add(subtotal);
        }

        order.setTotalAmount(total);

        // Persistir (CascadeType.ALL guarda los items automáticamente).
        // Inicializamos la colección lazy antes de salir de la transacción para poder
        // usarla fuera (en la llamada a Mercado Pago) sin sesión abierta.
        Order savedOrder = orderRepository.save(order);
        savedOrder.getItems().size();
        return savedOrder;
    }

    @Transactional(readOnly = true)
    public OrderResponse getOrderById(Long id) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Orden no encontrada con ID: " + id));
        return mapToResponse(order, null);
    }

    @Transactional(readOnly = true)
    public List<OrderResponse> getMyOrders(Long customerId) {
        return orderRepository.findByCustomerId(customerId).stream()
                .map(order -> mapToResponse(order, null))
                .toList();
    }

    @Transactional(readOnly = true)
    public Page<OrderResponse> getAllOrders(String search, OrderStatus status, String paymentStatus,
                                            LocalDate startDate, LocalDate endDate, Pageable pageable) {
        Specification<Order> spec = OrderSpecification.build(search, status, paymentStatus, startDate, endDate);
        Page<Order> orders = orderRepository.findAll(spec, pageable);
        return orders.map(order -> mapToResponse(order, null));
    }

    @Transactional
    public OrderResponse updateOrderStatus(Long id, ecommerce.features.order.dto.UpdateOrderStatusRequest request) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Orden no encontrada con ID: " + id));

        OrderStatus target = request.status();

        // PAID se asigna automáticamente al aprobarse el pago (consumidor de RabbitMQ)
        if (target == OrderStatus.PAID) {
            throw new IllegalStateException("El estado PAID se asigna automáticamente al aprobarse el pago");
        }

        if (!order.getStatus().canTransitionTo(target)) {
            throw new IllegalStateException("Transición inválida: " + order.getStatus() + " -> " + target);
        }

        order.setStatus(target);
        Order savedOrder = orderRepository.save(order);
        return mapToResponse(savedOrder, null);
    }

    @Transactional
    public OrderResponse cancelOrder(Long id, Long requesterId, boolean requesterIsAdmin) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Orden no encontrada con ID: " + id));

        if (!requesterIsAdmin && !order.getCustomerId().equals(requesterId)) {
            throw new AccessDeniedException("No tenés permiso para cancelar esta orden");
        }

        if (order.getStatus() != OrderStatus.PENDING_PAYMENT) {
            throw new IllegalStateException("Solo se puede cancelar una orden pendiente de pago");
        }

        order.setStatus(OrderStatus.CANCELLED);
        Order savedOrder = orderRepository.save(order);
        return mapToResponse(savedOrder, null);
    }

    private OrderResponse mapToResponse(Order order, String paymentUrl) {
        return orderMapper.toResponse(order, paymentUrl, resolvePaymentStatus(order));
    }

    private String resolvePaymentStatus(Order order) {
        List<Payment> payments = paymentRepository.findLatestByOrderId(order.getId());
        if (!payments.isEmpty()) {
            return switch (payments.get(0).getStatus()) {
                case APPROVED -> "APPROVED";
                case PENDING -> "PENDING";
                case REJECTED, REFUNDED -> "REJECTED";
            };
        }
        return switch (order.getStatus()) {
            case PAID, PROCESSING, DELIVERED -> "APPROVED";
            case CANCELLED -> "REJECTED";
            case PENDING_PAYMENT -> "PENDING";
        };
    }

    private String generateOrderNumber() {
        String timestamp = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"));
        String randomSuffix = UUID.randomUUID().toString().substring(0, 4).toUpperCase();
        return "ORD-" + timestamp + "-" + randomSuffix;
    }
}