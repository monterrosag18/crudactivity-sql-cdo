-- Creación de la base de datos (descomentar si se corre como superusuario en un entorno nuevo)
-- DROP DATABASE IF EXISTS delivery_ops;
-- CREATE DATABASE delivery_ops;
-- \c delivery_ops;

-- Tipos enum que necesitamos para la lógica de los estados
CREATE TYPE order_status AS ENUM ('CREATED', 'PAID', 'IN_PROGRESS', 'DELIVERED', 'CANCELED', 'REFUNDED');
CREATE TYPE payment_status AS ENUM ('PENDING', 'APPROVED', 'FAILED');
CREATE TYPE fulfillment_status AS ENUM ('PENDING', 'ASSIGNED', 'DONE', 'FAILED');
CREATE TYPE payment_method AS ENUM ('CREDIT_CARD', 'PAYPAL', 'TRANSFER');

-- Tabla de clientes (los que compran)
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de vendedores o partners
CREATE TABLE sellers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Categorías para organizar el catálogo
CREATE TABLE categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT
);

-- Productos digitales
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    seller_id INT NOT NULL REFERENCES sellers(id) ON DELETE CASCADE,
    category_id INT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Pedidos (cabecera)
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
    status order_status DEFAULT 'CREATED',
    total_amount DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Detalles del pedido (los ítems)
CREATE TABLE order_items (
    id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0)
);

-- Historial de pagos
CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    method payment_method NOT NULL,
    status payment_status DEFAULT 'PENDING',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Gestión del fulfillment (operativo)
CREATE TABLE fulfillments (
    id SERIAL PRIMARY KEY,
    order_id INT UNIQUE NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    status fulfillment_status DEFAULT 'PENDING',
    assigned_to VARCHAR(100),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Auditoría: historial de cambios de estado del pedido
CREATE TABLE order_status_history (
    id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    from_status order_status,
    to_status order_status NOT NULL,
    changed_by VARCHAR(100) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices (Se piden mínimo 2)

-- Índice 1: Para cuando queremos filtrar rápidamente los pedidos por cliente y su estado actual
CREATE INDEX idx_orders_customer_status ON orders(customer_id, status);

-- Índice 2: Muy útil para saber si un pedido ya tiene un pago aprobado, agiliza la validación
CREATE INDEX idx_payments_order_status ON payments(order_id, status);
