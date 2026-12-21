-- =====================================================================
-- data-seed-defensa.sql
-- Seed de datos realistas para la defensa - Base: ppdb (MySQL 8.0.33)
-- Contenedor: mysql-pp2
--
-- Ejecutar con:
--   docker exec -i mysql-pp2 mysql -uroot -pverysecret ppdb \
--     --default-character-set=utf8mb4 < data-seed-defensa.sql
--
-- REGLAS:
--   * NO modifica roles, categories, products ni el admin existente.
--   * Pensado para correr UNA vez sobre usuarios/órdenes limpios.
--   * Password de todos los clientes: user1234 (BCrypt strength 10)
--   * orders.id se inserta explícito (1..38) porque esa tabla NO tiene
--     auto_increment (Hibernate usa el generador por tabla orders_seq,
--     cuyo next_val=2001 queda reservado para las órdenes nuevas de la app).
-- =====================================================================

USE ppdb;
SET NAMES utf8mb4;

-- ══════════════════════════════════════════════════════════════════
-- 0) ALINEAR ENUM DE stock_movements.reason CON EL ENUM JAVA
--    La columna fue creada con 6 valores (sin PURCHASE) por una versión
--    anterior del enum StockMovementReason. Se agrega PURCHASE en el
--    orden de declaración del enum Java actual para que la app pueda
--    registrar ese motivo y el seed pueda usarlo.
-- ══════════════════════════════════════════════════════════════════
ALTER TABLE stock_movements
  MODIFY reason ENUM('PURCHASE','MANUAL_ADJUSTMENT','DAMAGED_GOODS','SUPPLIER_REFRESH','CUSTOMER_SALE','RESELLER_SALE','SALE_CANCELED') NOT NULL;

START TRANSACTION;

-- ══════════════════════════════════════════════════════════════════
-- 1) CLIENTES (12) - password = user1234 (BCrypt $2a$10$)
-- ══════════════════════════════════════════════════════════════════
INSERT INTO users (name, last_name, email, password, enabled) VALUES
('Martín',   'Gutiérrez',  'martin.gutierrez@gmail.com',  '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Lucía',    'Fernández',  'lucia.fernandez@gmail.com',   '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Diego',    'Ramírez',    'diego.ramirez@gmail.com',     '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Sofía',    'Herrera',    'sofia.herrera@gmail.com',     '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Facundo',  'Álvarez',    'facundo.alvarez@gmail.com',   '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Valentina','Castro',     'valentina.castro@gmail.com',  '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Nicolás',  'Peralta',    'nicolas.peralta@gmail.com',   '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Camila',   'Rojas',      'camila.rojas@gmail.com',      '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Agustín',  'Morales',    'agustin.morales@gmail.com',   '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Florencia','Díaz',       'florencia.diaz@gmail.com',    '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Joaquín',  'Sosa',       'joaquin.sosa@gmail.com',      '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1),
('Martina',  'Luna',       'martina.luna@gmail.com',      '$2a$10$4YhgDttwGjxP7u9mKUO1ze05uOwkqepJxrH/rq6zs.vtcZiL3mxaC', 1);

-- ══════════════════════════════════════════════════════════════════
-- 2) VINCULAR CLIENTES CON ROLE_USER (por subquery, nada hardcodeado)
-- ══════════════════════════════════════════════════════════════════
INSERT INTO users_roles (user_id, role_id)
SELECT u.id, (SELECT id FROM roles WHERE name = 'ROLE_USER')
FROM users u
WHERE u.email IN (
  'martin.gutierrez@gmail.com',
  'lucia.fernandez@gmail.com',
  'diego.ramirez@gmail.com',
  'sofia.herrera@gmail.com',
  'facundo.alvarez@gmail.com',
  'valentina.castro@gmail.com',
  'nicolas.peralta@gmail.com',
  'camila.rojas@gmail.com',
  'agustin.morales@gmail.com',
  'florencia.diaz@gmail.com',
  'joaquin.sosa@gmail.com',
  'martina.luna@gmail.com'
);

-- ══════════════════════════════════════════════════════════════════
-- 3) ÓRDENES (38 = 18 noviembre + 20 diciembre)
--    id explícito (tabla sin auto_increment), total_amount = suma exacta
--    de los subtotales de sus ítems.
-- ══════════════════════════════════════════════════════════════════
INSERT INTO orders (id, order_number, status, customer_id, total_amount, created_at, updated_at) VALUES

-- ── Noviembre 2026 ────────────────────────────────────────────────
(1,  'ORD-20261102091500-K2M9', 'DELIVERED',       (SELECT id FROM users WHERE email='martin.gutierrez@gmail.com'),  268000.00, '2026-11-02 09:15:00', '2026-11-04 09:15:00'),
(2,  'ORD-20261103114000-Q7X4', 'DELIVERED',       (SELECT id FROM users WHERE email='lucia.fernandez@gmail.com'),   270000.00, '2026-11-03 11:40:00', '2026-11-05 11:40:00'),
(3,  'ORD-20261104162200-T3B8', 'CANCELLED',       (SELECT id FROM users WHERE email='diego.ramirez@gmail.com'),     980000.00, '2026-11-04 16:22:00', '2026-11-04 16:52:00'),
(4,  'ORD-20261105100500-W8N2', 'DELIVERED',       (SELECT id FROM users WHERE email='sofia.herrera@gmail.com'),     237000.00, '2026-11-05 10:05:00', '2026-11-07 10:05:00'),
(5,  'ORD-20261106183300-J5H6', 'DELIVERED',       (SELECT id FROM users WHERE email='facundo.alvarez@gmail.com'),   220000.00, '2026-11-06 18:33:00', '2026-11-08 18:33:00'),
(6,  'ORD-20261108121000-P9R3', 'CANCELLED',       (SELECT id FROM users WHERE email='valentina.castro@gmail.com'),  670000.00, '2026-11-08 12:10:00', '2026-11-08 12:40:00'),
(7,  'ORD-20261109154700-M4C7', 'DELIVERED',       (SELECT id FROM users WHERE email='nicolas.peralta@gmail.com'),   116000.00, '2026-11-09 15:47:00', '2026-11-11 15:47:00'),
(8,  'ORD-20261110095800-Z6K1', 'PROCESSING',      (SELECT id FROM users WHERE email='camila.rojas@gmail.com'),      345000.00, '2026-11-10 09:58:00', '2026-11-11 09:58:00'),
(9,  'ORD-20261111201200-B2T5', 'DELIVERED',       (SELECT id FROM users WHERE email='agustin.morales@gmail.com'),   415000.00, '2026-11-11 20:12:00', '2026-11-13 20:12:00'),
(10, 'ORD-20261113083000-G8W9', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='florencia.diaz@gmail.com'),    142000.00, '2026-11-13 08:30:00', '2026-11-13 08:30:00'),
(11, 'ORD-20261114142500-D3S6', 'DELIVERED',       (SELECT id FROM users WHERE email='joaquin.sosa@gmail.com'),      1075000.00, '2026-11-14 14:25:00', '2026-11-16 14:25:00'),
(12, 'ORD-20261116110200-F1L8', 'DELIVERED',       (SELECT id FROM users WHERE email='martina.luna@gmail.com'),      174000.00, '2026-11-16 11:02:00', '2026-11-18 11:02:00'),
(13, 'ORD-20261118174400-H9P4', 'CANCELLED',       (SELECT id FROM users WHERE email='martin.gutierrez@gmail.com'),  865000.00, '2026-11-18 17:44:00', '2026-11-18 18:14:00'),
(14, 'ORD-20261119103600-C6J7', 'DELIVERED',       (SELECT id FROM users WHERE email='lucia.fernandez@gmail.com'),   193000.00, '2026-11-19 10:36:00', '2026-11-21 10:36:00'),
(15, 'ORD-20261121131800-R2Q3', 'DELIVERED',       (SELECT id FROM users WHERE email='diego.ramirez@gmail.com'),     494000.00, '2026-11-21 13:18:00', '2026-11-23 13:18:00'),
(16, 'ORD-20261123095000-U7E2', 'DELIVERED',       (SELECT id FROM users WHERE email='sofia.herrera@gmail.com'),     315000.00, '2026-11-23 09:50:00', '2026-11-25 09:50:00'),
(17, 'ORD-20261125160800-V5Y8', 'PROCESSING',      (SELECT id FROM users WHERE email='facundo.alvarez@gmail.com'),   670000.00, '2026-11-25 16:08:00', '2026-11-26 16:08:00'),
(18, 'ORD-20261127124100-N3A6', 'DELIVERED',       (SELECT id FROM users WHERE email='valentina.castro@gmail.com'),  328000.00, '2026-11-27 12:41:00', '2026-11-29 12:41:00'),

-- ── Diciembre 2026 ────────────────────────────────────────────────
(19, 'ORD-20261201101200-X4H1', 'DELIVERED',       (SELECT id FROM users WHERE email='nicolas.peralta@gmail.com'),   210000.00, '2026-12-01 10:12:00', '2026-12-03 10:12:00'),
(20, 'ORD-20261201153000-L9Z7', 'PROCESSING',      (SELECT id FROM users WHERE email='camila.rojas@gmail.com'),      980000.00, '2026-12-01 15:30:00', '2026-12-02 15:30:00'),
(21, 'ORD-20261202094500-E2M5', 'DELIVERED',       (SELECT id FROM users WHERE email='agustin.morales@gmail.com'),   193000.00, '2026-12-02 09:45:00', '2026-12-04 09:45:00'),
(22, 'ORD-20261203182000-S7K3', 'CANCELLED',       (SELECT id FROM users WHERE email='florencia.diaz@gmail.com'),    670000.00, '2026-12-03 18:20:00', '2026-12-03 18:50:00'),
(23, 'ORD-20261204113300-O6R8', 'DELIVERED',       (SELECT id FROM users WHERE email='joaquin.sosa@gmail.com'),      440000.00, '2026-12-04 11:33:00', '2026-12-06 11:33:00'),
(24, 'ORD-20261205140500-I3T2', 'DELIVERED',       (SELECT id FROM users WHERE email='martina.luna@gmail.com'),      237000.00, '2026-12-05 14:05:00', '2026-12-07 14:05:00'),
(25, 'ORD-20261206105500-A8W4', 'DELIVERED',       (SELECT id FROM users WHERE email='martin.gutierrez@gmail.com'),  195000.00, '2026-12-06 10:55:00', '2026-12-08 10:55:00'),
(26, 'ORD-20261208164000-Y1P6', 'PROCESSING',      (SELECT id FROM users WHERE email='lucia.fernandez@gmail.com'),   326000.00, '2026-12-08 16:40:00', '2026-12-09 16:40:00'),
(27, 'ORD-20261209092500-B9G3', 'DELIVERED',       (SELECT id FROM users WHERE email='diego.ramirez@gmail.com'),     1200000.00, '2026-12-09 09:25:00', '2026-12-11 09:25:00'),
(28, 'ORD-20261210124800-U4N8', 'CANCELLED',       (SELECT id FROM users WHERE email='sofia.herrera@gmail.com'),     284000.00, '2026-12-10 12:48:00', '2026-12-10 13:18:00'),
(29, 'ORD-20261211151200-C7Q5', 'DELIVERED',       (SELECT id FROM users WHERE email='facundo.alvarez@gmail.com'),   174000.00, '2026-12-11 15:12:00', '2026-12-13 15:12:00'),
(30, 'ORD-20261212103000-K1J9', 'DELIVERED',       (SELECT id FROM users WHERE email='valentina.castro@gmail.com'),  230000.00, '2026-12-12 10:30:00', '2026-12-14 10:30:00'),
(31, 'ORD-20261213180500-M6F2', 'PROCESSING',      (SELECT id FROM users WHERE email='nicolas.peralta@gmail.com'),   865000.00, '2026-12-13 18:05:00', '2026-12-14 18:05:00'),
(32, 'ORD-20261214112200-R8D7', 'DELIVERED',       (SELECT id FROM users WHERE email='camila.rojas@gmail.com'),      352000.00, '2026-12-14 11:22:00', '2026-12-16 11:22:00'),
(33, 'ORD-20261215093800-H3T6', 'PAID',            (SELECT id FROM users WHERE email='agustin.morales@gmail.com'),   220000.00, '2026-12-15 09:38:00', '2026-12-15 12:38:00'),
(34, 'ORD-20261216135500-N5Z1', 'DELIVERED',       (SELECT id FROM users WHERE email='florencia.diaz@gmail.com'),    328000.00, '2026-12-16 13:55:00', '2026-12-18 13:55:00'),
(35, 'ORD-20261217100800-P2C4', 'PAID',            (SELECT id FROM users WHERE email='joaquin.sosa@gmail.com'),      980000.00, '2026-12-17 10:08:00', '2026-12-17 13:08:00'),
(36, 'ORD-20261218162700-G6W8', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='martina.luna@gmail.com'),      95000.00,  '2026-12-18 16:27:00', '2026-12-18 16:27:00'),
(37, 'ORD-20261219121500-J9M3', 'PAID',            (SELECT id FROM users WHERE email='martin.gutierrez@gmail.com'),  415000.00, '2026-12-19 12:15:00', '2026-12-19 15:15:00'),
(38, 'ORD-20261220104400-X2L5', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='lucia.fernandez@gmail.com'),   142000.00, '2026-12-20 10:44:00', '2026-12-20 10:44:00');

-- ══════════════════════════════════════════════════════════════════
-- 4) ÍTEMS DE ÓRDENES
--    subtotal = unit_price * quantity (precios históricos exactos)
-- ══════════════════════════════════════════════════════════════════
INSERT INTO order_items (order_id, product_id, product_name, quantity, unit_price, subtotal) VALUES

-- ── Noviembre 2026 ────────────────────────────────────────────────
((SELECT id FROM orders WHERE order_number='ORD-20261102091500-K2M9'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261102091500-K2M9'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261103114000-Q7X4'), 2, 'Freidora de Aire Digital 5L',             2, 135000.00, 270000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261104162200-T3B8'), 4, 'Aire Acondicionado Split Inverter 3200W', 1, 980000.00, 980000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261105100500-W8N2'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261105100500-W8N2'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261106183300-J5H6'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261108121000-P9R3'), 7, 'Smart TV 50" 4K UHD',                     1, 670000.00, 670000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261109154700-M4C7'), 3, 'Pava Eléctrica Mate 1.7L',                2,  58000.00, 116000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261110095800-Z6K1'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261110095800-Z6K1'), 2, 'Freidora de Aire Digital 5L',             1, 135000.00, 135000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261111201200-B2T5'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261111201200-B2T5'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261113083000-G8W9'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261114142500-D3S6'), 4, 'Aire Acondicionado Split Inverter 3200W', 1, 980000.00, 980000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261114142500-D3S6'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261116110200-F1L8'), 3, 'Pava Eléctrica Mate 1.7L',                3,  58000.00, 174000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261118174400-H9P4'), 7, 'Smart TV 50" 4K UHD',                     1, 670000.00, 670000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261118174400-H9P4'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261119103600-C6J7'), 2, 'Freidora de Aire Digital 5L',             1, 135000.00, 135000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261119103600-C6J7'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261121131800-R2Q3'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261121131800-R2Q3'), 6, 'Estufa Eléctrica Panel Vitroconvector',   2, 142000.00, 284000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261123095000-U7E2'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261123095000-U7E2'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261125160800-V5Y8'), 7, 'Smart TV 50" 4K UHD',                     1, 670000.00, 670000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261127124100-N3A6'), 2, 'Freidora de Aire Digital 5L',             2, 135000.00, 270000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261127124100-N3A6'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),

-- ── Diciembre 2026 ────────────────────────────────────────────────
((SELECT id FROM orders WHERE order_number='ORD-20261201101200-X4H1'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261201153000-L9Z7'), 4, 'Aire Acondicionado Split Inverter 3200W', 1, 980000.00, 980000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261202094500-E2M5'), 2, 'Freidora de Aire Digital 5L',             1, 135000.00, 135000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261202094500-E2M5'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261203182000-S7K3'), 7, 'Smart TV 50" 4K UHD',                     1, 670000.00, 670000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261204113300-O6R8'), 9, 'Monitor IPS 24" Full HD',                 2, 220000.00, 440000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261205140500-I3T2'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261205140500-I3T2'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261206105500-A8W4'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261208164000-Y1P6'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261208164000-Y1P6'), 3, 'Pava Eléctrica Mate 1.7L',                2,  58000.00, 116000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261209092500-B9G3'), 4, 'Aire Acondicionado Split Inverter 3200W', 1, 980000.00, 980000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261209092500-B9G3'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261210124800-U4N8'), 6, 'Estufa Eléctrica Panel Vitroconvector',   2, 142000.00, 284000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261211151200-C7Q5'), 3, 'Pava Eléctrica Mate 1.7L',                3,  58000.00, 174000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261212103000-K1J9'), 2, 'Freidora de Aire Digital 5L',             1, 135000.00, 135000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261212103000-K1J9'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261213180500-M6F2'), 7, 'Smart TV 50" 4K UHD',                     1, 670000.00, 670000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261213180500-M6F2'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261214112200-R8D7'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261214112200-R8D7'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261215093800-H3T6'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261216135500-N5Z1'), 2, 'Freidora de Aire Digital 5L',             2, 135000.00, 270000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261216135500-N5Z1'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261217100800-P2C4'), 4, 'Aire Acondicionado Split Inverter 3200W', 1, 980000.00, 980000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261218162700-G6W8'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261219121500-J9M3'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261219121500-J9M3'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261220104400-X2L5'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00);

-- ══════════════════════════════════════════════════════════════════
-- 5) PAGOS (1 por orden) - Mercado Pago
--    APPROVED -> external MP-SEED-*; PENDING -> external NULL
-- ══════════════════════════════════════════════════════════════════
INSERT INTO payments (order_id, amount, currency, provider, external_transaction_id, status, status_detail, created_at, updated_at) VALUES

-- ── Noviembre 2026 ────────────────────────────────────────────────
((SELECT id FROM orders WHERE order_number='ORD-20261102091500-K2M9'),  268000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-K2M9', 'APPROVED', 'accredited',                       '2026-11-02 09:18:00', '2026-11-02 09:18:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261103114000-Q7X4'),  270000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-Q7X4', 'APPROVED', 'accredited',                       '2026-11-03 11:43:00', '2026-11-03 11:43:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261104162200-T3B8'),  980000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-T3B8', 'REJECTED', 'cc_rejected_other_reason',         '2026-11-04 16:25:00', '2026-11-04 16:25:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261105100500-W8N2'),  237000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-W8N2', 'APPROVED', 'accredited',                       '2026-11-05 10:08:00', '2026-11-05 10:08:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261106183300-J5H6'),  220000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-J5H6', 'APPROVED', 'accredited',                       '2026-11-06 18:36:00', '2026-11-06 18:36:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261108121000-P9R3'),  670000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-P9R3', 'REJECTED', 'cc_rejected_insufficient_amount',  '2026-11-08 12:14:00', '2026-11-08 12:14:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261109154700-M4C7'),  116000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-M4C7', 'APPROVED', 'accredited',                       '2026-11-09 15:50:00', '2026-11-09 15:50:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261110095800-Z6K1'),  345000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-Z6K1', 'APPROVED', 'accredited',                       '2026-11-10 10:01:00', '2026-11-10 10:01:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261111201200-B2T5'),  415000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-B2T5', 'APPROVED', 'accredited',                       '2026-11-11 20:15:00', '2026-11-11 20:15:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261113083000-G8W9'),  142000.00, 'ARS', 'MERCADO_PAGO', NULL,           'PENDING',  'pending_waiting_payment',           '2026-11-13 08:30:00', '2026-11-13 08:30:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261114142500-D3S6'), 1075000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-D3S6', 'APPROVED', 'accredited',                       '2026-11-14 14:28:00', '2026-11-14 14:28:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261116110200-F1L8'),  174000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-F1L8', 'APPROVED', 'accredited',                       '2026-11-16 11:05:00', '2026-11-16 11:05:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261118174400-H9P4'),  865000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-H9P4', 'REJECTED', 'cc_rejected_other_reason',         '2026-11-18 17:47:00', '2026-11-18 17:47:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261119103600-C6J7'),  193000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-C6J7', 'APPROVED', 'accredited',                       '2026-11-19 10:39:00', '2026-11-19 10:39:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261121131800-R2Q3'),  494000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-R2Q3', 'APPROVED', 'accredited',                       '2026-11-21 13:21:00', '2026-11-21 13:21:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261123095000-U7E2'),  315000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-U7E2', 'APPROVED', 'accredited',                       '2026-11-23 09:53:00', '2026-11-23 09:53:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261125160800-V5Y8'),  670000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-V5Y8', 'APPROVED', 'accredited',                       '2026-11-25 16:11:00', '2026-11-25 16:11:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261127124100-N3A6'),  328000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-N3A6', 'APPROVED', 'accredited',                       '2026-11-27 12:44:00', '2026-11-27 12:44:00'),

-- ── Diciembre 2026 ────────────────────────────────────────────────
((SELECT id FROM orders WHERE order_number='ORD-20261201101200-X4H1'),  210000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-X4H1', 'APPROVED', 'accredited',                       '2026-12-01 10:15:00', '2026-12-01 10:15:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261201153000-L9Z7'),  980000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-L9Z7', 'APPROVED', 'accredited',                       '2026-12-01 15:33:00', '2026-12-01 15:33:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261202094500-E2M5'),  193000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-E2M5', 'APPROVED', 'accredited',                       '2026-12-02 09:48:00', '2026-12-02 09:48:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261203182000-S7K3'),  670000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-S7K3', 'REJECTED', 'cc_rejected_other_reason',         '2026-12-03 18:23:00', '2026-12-03 18:23:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261204113300-O6R8'),  440000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-O6R8', 'APPROVED', 'accredited',                       '2026-12-04 11:36:00', '2026-12-04 11:36:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261205140500-I3T2'),  237000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-I3T2', 'APPROVED', 'accredited',                       '2026-12-05 14:08:00', '2026-12-05 14:08:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261206105500-A8W4'),  195000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-A8W4', 'APPROVED', 'accredited',                       '2026-12-06 10:58:00', '2026-12-06 10:58:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261208164000-Y1P6'),  326000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-Y1P6', 'APPROVED', 'accredited',                       '2026-12-08 16:43:00', '2026-12-08 16:43:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261209092500-B9G3'), 1200000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-B9G3', 'APPROVED', 'accredited',                       '2026-12-09 09:28:00', '2026-12-09 09:28:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261210124800-U4N8'),  284000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-U4N8', 'REJECTED', 'cc_rejected_other_reason',         '2026-12-10 12:51:00', '2026-12-10 12:51:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261211151200-C7Q5'),  174000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-C7Q5', 'APPROVED', 'accredited',                       '2026-12-11 15:15:00', '2026-12-11 15:15:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261212103000-K1J9'),  230000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-K1J9', 'APPROVED', 'accredited',                       '2026-12-12 10:33:00', '2026-12-12 10:33:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261213180500-M6F2'),  865000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-M6F2', 'APPROVED', 'accredited',                       '2026-12-13 18:08:00', '2026-12-13 18:08:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261214112200-R8D7'),  352000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-R8D7', 'APPROVED', 'accredited',                       '2026-12-14 11:25:00', '2026-12-14 11:25:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261215093800-H3T6'),  220000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-H3T6', 'APPROVED', 'accredited',                       '2026-12-15 09:41:00', '2026-12-15 09:41:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261216135500-N5Z1'),  328000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-N5Z1', 'APPROVED', 'accredited',                       '2026-12-16 13:58:00', '2026-12-16 13:58:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261217100800-P2C4'),  980000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-P2C4', 'APPROVED', 'accredited',                       '2026-12-17 10:11:00', '2026-12-17 10:11:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261218162700-G6W8'),   95000.00, 'ARS', 'MERCADO_PAGO', NULL,           'PENDING',  'pending_waiting_payment',           '2026-12-18 16:27:00', '2026-12-18 16:27:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261219121500-J9M3'),  415000.00, 'ARS', 'MERCADO_PAGO', 'MP-SEED-J9M3', 'APPROVED', 'accredited',                       '2026-12-19 12:18:00', '2026-12-19 12:18:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261220104400-X2L5'),  142000.00, 'ARS', 'MERCADO_PAGO', NULL,           'PENDING',  'pending_waiting_payment',           '2026-12-20 10:44:00', '2026-12-20 10:44:00');

-- ══════════════════════════════════════════════════════════════════
-- 6) MOVIMIENTOS DE STOCK (23 registros)
-- ══════════════════════════════════════════════════════════════════
INSERT INTO stock_movements (product_id, quantity, reason, username, created_at) VALUES

-- Reposiciones iniciales (PURCHASE)
(1,  12, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:30:00'),
(2,  15, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:31:00'),
(3,   8, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:32:00'),
(4,   5, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:33:00'),
(5,  12, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:34:00'),
(6,  10, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:35:00'),
(7,   6, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:36:00'),
(8,   8, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:37:00'),
(9,  12, 'PURCHASE', 'Admin Sistema', '2026-11-01 08:38:00'),

-- Ajustes manuales (MANUAL_ADJUSTMENT)
(3,  -2, 'MANUAL_ADJUSTMENT', 'Admin Sistema', '2026-11-15 10:20:00'),
(5,  -1, 'MANUAL_ADJUSTMENT', 'Admin Sistema', '2026-11-22 09:15:00'),
(9,  -2, 'MANUAL_ADJUSTMENT', 'Admin Sistema', '2026-12-05 11:00:00'),

-- Ventas concretadas (CUSTOMER_SALE, negativo = egreso)
(1,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261102091500-K2M9)', '2026-11-02 09:20:00'),
(3,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261102091500-K2M9)', '2026-11-02 09:20:00'),
(2,  -2, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261103114000-Q7X4)', '2026-11-03 11:46:00'),
(2,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261202094500-E2M5)', '2026-12-02 09:50:00'),
(3,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261202094500-E2M5)', '2026-12-02 09:50:00'),
(4,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261209092500-B9G3)', '2026-12-09 09:30:00'),
(9,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261209092500-B9G3)', '2026-12-09 09:30:00'),
(2,  -2, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261216135500-N5Z1)', '2026-12-16 14:00:00'),
(3,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261216135500-N5Z1)', '2026-12-16 14:00:00'),
(4,  -1, 'CUSTOMER_SALE', 'SYSTEM (Order #ORD-20261217100800-P2C4)', '2026-12-17 10:13:00');

-- ══════════════════════════════════════════════════════════════════
-- 7) ÓRDENES PENDIENTES ADICIONALES (3 noviembre + 3 diciembre)
-- ══════════════════════════════════════════════════════════════════
INSERT INTO orders (id, order_number, status, customer_id, total_amount, created_at, updated_at) VALUES
(39, 'ORD-20261124153000-P6D2', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='nicolas.peralta@gmail.com'),  193000.00, '2026-11-24 15:30:00', '2026-11-24 15:30:00'),
(40, 'ORD-20261128100500-Q8R1', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='camila.rojas@gmail.com'),     220000.00, '2026-11-28 10:05:00', '2026-11-28 10:05:00'),
(41, 'ORD-20261129194000-S3T7', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='valentina.castro@gmail.com'), 337000.00, '2026-11-29 19:40:00', '2026-11-29 19:40:00'),
(42, 'ORD-20261217143500-U9B5', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='diego.ramirez@gmail.com'),     95000.00,  '2026-12-17 14:35:00', '2026-12-17 14:35:00'),
(43, 'ORD-20261218111000-V2M6', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='sofia.herrera@gmail.com'),    116000.00, '2026-12-18 11:10:00', '2026-12-18 11:10:00'),
(44, 'ORD-20261220123000-Z7L8', 'PENDING_PAYMENT', (SELECT id FROM users WHERE email='facundo.alvarez@gmail.com'),  210000.00, '2026-12-20 12:30:00', '2026-12-20 12:30:00');

INSERT INTO order_items (order_id, product_id, product_name, quantity, unit_price, subtotal) VALUES
((SELECT id FROM orders WHERE order_number='ORD-20261124153000-P6D2'), 2, 'Freidora de Aire Digital 5L',             1, 135000.00, 135000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261124153000-P6D2'), 3, 'Pava Eléctrica Mate 1.7L',                1,  58000.00,  58000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261128100500-Q8R1'), 9, 'Monitor IPS 24" Full HD',                 1, 220000.00, 220000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261129194000-S3T7'), 8, 'Barra de Sonido Bluetooth 2.1',           1, 195000.00, 195000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261129194000-S3T7'), 6, 'Estufa Eléctrica Panel Vitroconvector',   1, 142000.00, 142000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261217143500-U9B5'), 5, 'Ventilador de Pie Industrial 20"',        1,  95000.00,  95000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261218111000-V2M6'), 3, 'Pava Eléctrica Mate 1.7L',                2,  58000.00, 116000.00),
((SELECT id FROM orders WHERE order_number='ORD-20261220123000-Z7L8'), 1, 'Cafetera Express Acero Inox',             1, 210000.00, 210000.00);

INSERT INTO payments (order_id, amount, currency, provider, external_transaction_id, status, status_detail, created_at, updated_at) VALUES
((SELECT id FROM orders WHERE order_number='ORD-20261124153000-P6D2'), 193000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-11-24 15:30:00', '2026-11-24 15:30:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261128100500-Q8R1'), 220000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-11-28 10:05:00', '2026-11-28 10:05:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261129194000-S3T7'), 337000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-11-29 19:40:00', '2026-11-29 19:40:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261217143500-U9B5'),  95000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-12-17 14:35:00', '2026-12-17 14:35:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261218111000-V2M6'), 116000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-12-18 11:10:00', '2026-12-18 11:10:00'),
((SELECT id FROM orders WHERE order_number='ORD-20261220123000-Z7L8'), 210000.00, 'ARS', 'MERCADO_PAGO', NULL, 'PENDING', 'pending_waiting_payment', '2026-12-20 12:30:00', '2026-12-20 12:30:00');

COMMIT;
