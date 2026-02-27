-- PLUS: Cosas extra útiles de la BD

-- 1) Vista vw_order_summary (Para el dashboard general sin complicar el backend)
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT 
    o.id AS order_id, 
    c.name AS customer_name, 
    o.status, 
    o.total_amount, 
    pay.created_at AS approved_payment_date
FROM orders o
JOIN customers c ON o.customer_id = c.id
LEFT JOIN payments pay ON pay.order_id = o.id AND pay.status = 'APPROVED';

-- 2) Stored procedure sp_register_payment
CREATE OR REPLACE PROCEDURE sp_register_payment(
    p_order_id INT,
    p_amount DECIMAL,
    p_method payment_method
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_approved_count INT;
    v_order_status order_status;
BEGIN
    -- Validamos si de casualidad ya hay un pago aprobado para este pedido
    SELECT COUNT(*) INTO v_approved_count
    FROM payments
    WHERE order_id = p_order_id AND status = 'APPROVED';

    IF v_approved_count > 0 THEN
        -- Simulamos que si ya está pagado abortamos y no cobramos doble
        RAISE EXCEPTION 'Ojo! El pedido % ya tiene un pago aprobado registrado.', p_order_id;
    END IF;

    -- Si estamos limpios, procedemos a insertar el pago como APPROVED
    INSERT INTO payments (order_id, amount, method, status)
    VALUES (p_order_id, p_amount, p_method, 'APPROVED');

    -- Obtenemos el status actual del pedido
    SELECT status INTO v_order_status
    FROM orders WHERE id = p_order_id;

    -- Le damos el empujón actualizando el pedido a PAID
    -- Todo esto de forma atómica para no quedar con inconsistencias
    IF v_order_status = 'CREATED' THEN
        UPDATE orders SET status = 'PAID' WHERE id = p_order_id;
        
        -- Insertar el registro de auditoria, esto es clave
        INSERT INTO order_status_history (order_id, from_status, to_status, changed_by)
        VALUES (p_order_id, 'CREATED', 'PAID', 'sp_register_payment');
    END IF;

    COMMIT;
END;
$$;
