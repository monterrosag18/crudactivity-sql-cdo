-- DQL: Consultas operativas y avanzadas

-- ==========================================
-- A) Reportes de operación
-- ==========================================

-- 1. Resumen por pedido: order_id, customer, total_items, total_amount (Order + OrderItem + Customer)
SELECT 
    o.id AS order_id, 
    c.name AS customer_name, 
    SUM(oi.quantity) AS total_items, 
    o.total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, c.name, o.total_amount
ORDER BY o.id;

-- 2. Top 3 productos más vendidos
-- Por ingresos generados:
SELECT 
    p.name AS product_name, 
    SUM(oi.quantity) AS total_sold, 
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.id
JOIN orders o ON oi.order_id = o.id
WHERE o.status NOT IN ('CANCELED', 'REFUNDED') -- Solo contar plata que sí entró
GROUP BY p.name
ORDER BY total_revenue DESC
LIMIT 3;

-- Por mayor cantidad vendida:
SELECT 
    p.name AS product_name, 
    SUM(oi.quantity) AS total_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.id
JOIN orders o ON oi.order_id = o.id
WHERE o.status NOT IN ('CANCELED')
GROUP BY p.name
ORDER BY total_sold DESC
LIMIT 3;

-- 3. Top 3 sellers por ingresos en pedidos pagados (solo pago aprobado)
SELECT 
    s.name AS seller_name, 
    SUM(oi.quantity * oi.unit_price) AS total_income
FROM sellers s
JOIN products p ON p.seller_id = s.id
JOIN order_items oi ON oi.product_id = p.id
JOIN orders o ON oi.order_id = o.id
JOIN payments pay ON pay.order_id = o.id
WHERE pay.status = 'APPROVED'
GROUP BY s.name
ORDER BY total_income DESC
LIMIT 3;

-- 4. Clientes frecuentes: customers con 2 o más pedidos pagados y su total gastado
SELECT 
    c.name AS customer, 
    COUNT(DISTINCT o.id) AS paid_orders_count, 
    SUM(pay.amount) AS total_spent
FROM customers c
JOIN orders o ON o.customer_id = c.id
JOIN payments pay ON pay.order_id = o.id
WHERE pay.status = 'APPROVED'
GROUP BY c.id, c.name
HAVING COUNT(DISTINCT o.id) >= 2;

-- 5. Pedidos con inconsistencias (Para auditorías internas del equipo de soporte)

-- -> Inconsistencia 1: Pedidos en status como PAID o posterior, pero en nuestra base no hay pago aprobado
SELECT o.id AS order_id, o.status, o.total_amount
FROM orders o
LEFT JOIN payments pay ON pay.order_id = o.id AND pay.status = 'APPROVED'
WHERE o.status IN ('PAID', 'IN_PROGRESS', 'DELIVERED') 
  AND pay.id IS NULL;

-- -> Inconsistencia 2: Hay pago aprobado y efectivo, pero la orden está marcada como CREATED o CANCELED 
SELECT o.id AS order_id, o.status AS order_status, pay.amount AS approved_amount_received
FROM orders o
JOIN payments pay ON pay.order_id = o.id
WHERE pay.status = 'APPROVED' 
  AND o.status IN ('CREATED', 'CANCELED');


-- ==========================================
-- B) Avanzadas (subqueries / CTE / window functions)
-- ==========================================

-- 1. Último estado real de cada pedido usando OrderStatusHistory (sin fiarnos del orders_status.status)
WITH ranked_history AS (
    SELECT 
        order_id, 
        to_status, 
        changed_at,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY changed_at DESC) as rn
    FROM order_status_history
)
SELECT order_id, to_status AS real_last_status, changed_at
FROM ranked_history
WHERE rn = 1;

-- 2. Productos que nunca se han vendido (Para marketing, pa saber qué promocionar o retirar)
SELECT p.id, p.name 
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.id
WHERE oi.id IS NULL;

-- 3. Promedio de ticket por categoría (para saber en qué nicho nos dejan más dinero por orden promedio)
SELECT 
    cat.name AS category_name, 
    ROUND(AVG(o.total_amount), 2) AS avg_ticket_per_order
FROM categories cat
JOIN products p ON p.category_id = cat.id
JOIN order_items oi ON oi.product_id = p.id
JOIN orders o ON oi.order_id = o.id
JOIN payments pay ON pay.order_id = o.id
WHERE pay.status = 'APPROVED'
GROUP BY cat.name;

-- 4. Ranking mensual de clientes por gasto (window function para rankear con base a mes-año)
SELECT 
    TO_CHAR(pay.created_at, 'YYYY-MM') AS month_year,
    c.name AS customer_name,
    SUM(pay.amount) AS monthly_spent,
    RANK() OVER (PARTITION BY TO_CHAR(pay.created_at, 'YYYY-MM') ORDER BY SUM(pay.amount) DESC) as rank_pos
FROM customers c
JOIN orders o ON o.customer_id = c.id
JOIN payments pay ON pay.order_id = o.id
WHERE pay.status = 'APPROVED'
GROUP BY TO_CHAR(pay.created_at, 'YYYY-MM'), c.name;
