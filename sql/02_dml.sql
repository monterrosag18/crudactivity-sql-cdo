-- DML: Insertando datos realistas

-- 5 clientes
INSERT INTO customers (name, email) VALUES 
('Carlos Mendoza', 'carlos.mendoza@gmail.com'),
('Laura Gómez', 'laura.gomez12@yahoo.es'),
('Juan Pérez', 'juanperez99@hotmail.com'),
('Sofía Castro', 'sofi.castro@gmail.com'),
('Andrés Silva', 'andressilva.dev@gmail.com');

-- 3 sellers (vendedores)
INSERT INTO sellers (name, email) VALUES 
('Agencia DevPro', 'contacto@devpro.com'),
('UX Masters', 'hello@uxmasters.com'),
('SEO Ninjas', 'info@seoninjas.com');

-- 5 categorías
INSERT INTO categories (name, description) VALUES 
('Plantillas', 'Plantillas de Notion, Excel, etc.'),
('Auditorías', 'Revisión de código o estrategia SEO'),
('Mentorías', 'Sesiones en vivo 1 a 1'),
('Soporte', 'Soporte técnico por horas'),
('Cursos', 'Material grabado para autoestudio');

-- 10 productos
INSERT INTO products (seller_id, category_id, name, description, price) VALUES 
(1, 1, 'Plantilla Notion Gestión de Proyectos', 'Organiza tu equipo de trabajo rápido', 25.00),
(1, 4, 'Bolsa 5h Soporte React', 'Te ayudamos con tu código y bugs', 150.00),
(2, 3, 'Mentoría UX/UI 1h', 'Revisamos tu portafolio y te damos feedback', 50.00),
(2, 1, 'UI Kit Figma E-commerce', 'Componentes listos para usar en tus tiendas', 40.00),
(3, 2, 'Auditoría Técnica SEO', 'Revisión completa de Core Web Vitals', 200.00),
(3, 3, 'Mentoría Estrategia Contenidos 1h', 'Armamos un plan de acción a 6 meses', 60.00),
(1, 5, 'Curso Docker desde cero', 'Aprende a contenerizar apps fácil', 35.00),
(2, 5, 'Curso Figma avanzado', 'Prototipado interactivo y animaciones', 45.00),
(3, 1, 'Plantilla Looker Studio', 'Dashboard de analytics básico para clientes', 20.00),
(1, 2, 'Auditoría Seguridad Node.js', 'Buscamos vulnerabilidades en tu aplicación', 300.00);

-- 8 pedidos iniciales (Luego actualizamos los montos totales para que cuadren exacto)
INSERT INTO orders (customer_id, status, total_amount) VALUES 
(1, 'DELIVERED', 0),
(2, 'PAID', 0),
(3, 'CREATED', 0),
(4, 'REFUNDED', 0),
(5, 'IN_PROGRESS', 0),
(1, 'PAID', 0),
(2, 'CANCELED', 0),
(5, 'PAID', 0);

-- 16 order items repartidos entre las órdenes
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES 
(1, 1, 1, 25.00),
(1, 3, 1, 50.00),
(2, 2, 1, 150.00),
(3, 1, 1, 25.00),
(4, 5, 1, 200.00),
(5, 6, 1, 60.00),
(5, 3, 1, 50.00),
(6, 9, 1, 20.00),
(7, 7, 1, 35.00),
(8, 10, 1, 300.00),
(1, 4, 1, 40.00), 
(2, 1, 2, 25.00), 
(3, 8, 1, 45.00),
(4, 7, 1, 35.00),
(5, 2, 1, 150.00),
(6, 3, 1, 50.00);

-- Recalculamos los totales del pedido según los order_items recién metidos
UPDATE orders SET total_amount = (
    SELECT COALESCE(SUM(quantity * unit_price), 0)
    FROM order_items
    WHERE order_items.order_id = orders.id
);


-- Pagos (incluyendo fallos, reintentos y devoluciones)
INSERT INTO payments (order_id, amount, method, status) VALUES 
(1, 115.00, 'CREDIT_CARD', 'APPROVED'), -- Pasó de una
(2, 200.00, 'PAYPAL', 'FAILED'), -- Le faltaba saldo
(2, 200.00, 'CREDIT_CARD', 'APPROVED'), -- Con la tarjeta sí pasó
(3, 70.00, 'TRANSFER', 'PENDING'), -- Esperando confirmación de la transfe
(4, 235.00, 'CREDIT_CARD', 'APPROVED'), -- Pasó y después se devolvió (orden en REFUNDED)
(5, 260.00, 'CREDIT_CARD', 'FAILED'), 
(5, 260.00, 'CREDIT_CARD', 'FAILED'), 
(5, 260.00, 'PAYPAL', 'APPROVED'), -- Tuvo problemas con tarjeta, intentó con paypal
(6, 70.00, 'TRANSFER', 'APPROVED'),
(8, 360.00, 'PAYPAL', 'APPROVED');

-- Fulfillment para manejar el delivery interno de la operación 
INSERT INTO fulfillments (order_id, status, assigned_to) VALUES 
(1, 'DONE', 'soporte_juan'),
(2, 'PENDING', NULL),
(5, 'ASSIGNED', 'mentor_pedro'),
(6, 'DONE', 'sistema_auto'),
(8, 'ASSIGNED', 'audit_team_1');

-- Historial de estados (Auditoría de cómo se fue moviendo la orden)
INSERT INTO order_status_history (order_id, from_status, to_status, changed_by) VALUES 
(1, NULL, 'CREATED', 'system'),
(1, 'CREATED', 'PAID', 'stripe_webhook'),
(1, 'PAID', 'DELIVERED', 'fulfillment_team'),

(2, NULL, 'CREATED', 'system'),
(2, 'CREATED', 'PAID', 'paypal_webhook'),

(4, NULL, 'CREATED', 'system'),
(4, 'CREATED', 'PAID', 'stripe_webhook'),
(4, 'PAID', 'REFUNDED', 'soporte_admin'),

(5, NULL, 'CREATED', 'system'),
(5, 'CREATED', 'PAID', 'paypal_webhook'),
(5, 'PAID', 'IN_PROGRESS', 'mentor_pedro'),

(7, NULL, 'CREATED', 'system'),
(7, 'CREATED', 'CANCELED', 'system_timeout_daemon');

-- Un pequeño UPDATE para probar que todo va bien y normal:
-- Cambiamos el correo o activo de un partner que se le venció la membresia
UPDATE sellers SET email = 'contacto.actualizado@devpro.com' WHERE id = 1;
