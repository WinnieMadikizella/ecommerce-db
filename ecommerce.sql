-- E-commerce Store Relational Database
-- Normalized & Production-ready version
-- Author: Winnie Madikizella
-- =======================================================
-- 1. Create database
CREATE DATABASE ecommerce_store;
USE ecommerce_store;

-- 2. Lookup Tables
-- Currencies (e.g., USD, KES, EUR)
CREATE TABLE currencies (
    code VARCHAR(10) PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

-- Payment Methods (e.g., Card, Mpesa, PayPal)
CREATE TABLE payment_methods (
    id INT AUTO_INCREMENT PRIMARY KEY,
    method_name VARCHAR(50) NOT NULL UNIQUE
);

-- Payment Statuses (e.g., pending, completed, failed)
CREATE TABLE payment_statuses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    status_name VARCHAR(50) NOT NULL UNIQUE
);

-- Order Statuses (e.g., pending, shipped, delivered, cancelled)
CREATE TABLE order_statuses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    status_name VARCHAR(50) NOT NULL UNIQUE
);

-- 3. Core Business Tables

-- Users (customers)
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Products (catalog)
CREATE TABLE products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Product Variants (different sizes/colors of a product)
CREATE TABLE product_variants (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    variant_name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    stock_qty INT NOT NULL DEFAULT 0,
    currency_code VARCHAR(10) NOT NULL,
    CONSTRAINT fk_variant_product FOREIGN KEY (product_id) 
        REFERENCES products(id)
        ON UPDATE CASCADE 
        ON DELETE CASCADE,        -- delete variants if product is removed
    CONSTRAINT fk_variant_currency FOREIGN KEY (currency_code) 
        REFERENCES currencies(code)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT        -- prevent deleting a currency if variants exist
);

-- Orders
CREATE TABLE orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    status_id INT NOT NULL,
    currency_code VARCHAR(10) NOT NULL,
    payment_method_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_orders_user FOREIGN KEY (user_id) 
        REFERENCES users(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT,       -- keep user_id in sync, prevent deleting users with orders
    CONSTRAINT fk_orders_status FOREIGN KEY (status_id) 
        REFERENCES order_statuses(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT,
    CONSTRAINT fk_orders_currency FOREIGN KEY (currency_code) 
        REFERENCES currencies(code)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT,
    CONSTRAINT fk_orders_payment_method FOREIGN KEY (payment_method_id) 
        REFERENCES payment_methods(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT
);

-- Order Items
CREATE TABLE order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    variant_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) 
        REFERENCES orders(id)
        ON UPDATE CASCADE 
        ON DELETE CASCADE,        -- delete items if order is deleted
    CONSTRAINT fk_order_items_variant FOREIGN KEY (variant_id) 
        REFERENCES product_variants(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT        -- prevent deleting variant if tied to orders
);

-- Payments
CREATE TABLE payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    currency_code VARCHAR(10) NOT NULL,
    payment_method_id INT NOT NULL,
    status_id INT NOT NULL,
    paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id) 
        REFERENCES orders(id)
        ON UPDATE CASCADE 
        ON DELETE CASCADE,        -- delete payment if order is deleted
    CONSTRAINT fk_payments_currency FOREIGN KEY (currency_code) 
        REFERENCES currencies(code)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT,
    CONSTRAINT fk_payments_method FOREIGN KEY (payment_method_id) 
        REFERENCES payment_methods(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT,
    CONSTRAINT fk_payments_status FOREIGN KEY (status_id) 
        REFERENCES payment_statuses(id)
        ON UPDATE CASCADE 
        ON DELETE RESTRICT
);

-- 4. Indexing & Performance Suggestions
CREATE INDEX idx_orders_created_at ON orders(created_at);

CREATE INDEX idx_product_variants_stock ON product_variants(product_id, stock_qty);

-- 5 Sample Seed Data
-- Lookup data
INSERT INTO currencies (code, name) VALUES
('USD', 'US Dollar'),
('KES', 'Kenyan Shilling'),
('EUR', 'Euro');

INSERT INTO payment_methods (method_name) VALUES
('Credit Card'),
('Mpesa'),
('PayPal');

INSERT INTO payment_statuses (status_name) VALUES
('Pending'),
('Completed'),
('Failed');

INSERT INTO order_statuses (status_name) VALUES
('Pending'),
('Shipped'),
('Delivered'),
('Cancelled');

-- Users
INSERT INTO users (name, email) VALUES
('Alice Johnson', 'alice@example.com'),
('Brian Otieno', 'brian@example.com');

-- Products & Variants
INSERT INTO products (name, description, category) VALUES
('Laptop', 'High-performance business laptop', 'Electronics'),
('Running Shoes', 'Lightweight running shoes', 'Footwear');

INSERT INTO product_variants (product_id, variant_name, price, stock_qty, currency_code) VALUES
(1, 'Laptop - 16GB RAM', 1200.00, 10, 'USD'),
(1, 'Laptop - 32GB RAM', 1500.00, 5, 'USD'),
(2, 'Shoes - Size 42', 80.00, 20, 'USD'),
(2, 'Shoes - Size 44', 80.00, 15, 'USD');

-- Orders
INSERT INTO orders (user_id, status_id, currency_code, payment_method_id) VALUES
(1, 1, 'USD', 1),
(2, 2, 'USD', 2);

-- Order Items
INSERT INTO order_items (order_id, variant_id, quantity, unit_price) VALUES
(1, 1, 1, 1200.00),
(2, 3, 2, 80.00);

-- Payments
INSERT INTO payments (order_id, amount, currency_code, payment_method_id, status_id) VALUES
(1, 1200.00, 'USD', 1, 2),
(2, 160.00, 'USD', 2, 2);

-- End of Schema + Demo Data
-- =======================================================

-- 6 Sample Reporting Queries

-- Retail Managers: Check product stock levels
SELECT p.name AS product,
       v.variant_name,
       v.stock_qty,
       v.price,
       v.currency_code
FROM product_variants v
JOIN products p ON v.product_id = p.id
ORDER BY v.stock_qty ASC;

-- Finance Teams: Monthly revenue report
SELECT DATE_FORMAT(paid_at, '%Y-%m') AS month,
       SUM(amount) AS total_revenue,
       c.name AS currency
FROM payments pm
JOIN currencies c ON pm.currency_code = c.code
WHERE pm.status_id = (SELECT id FROM payment_statuses WHERE status_name = 'Completed')
GROUP BY month, currency
ORDER BY month DESC;

-- Customer Orders Overview
SELECT u.name AS customer,
       o.id AS order_id,
       s.status_name AS order_status,
       SUM(oi.quantity * oi.unit_price) AS order_total,
       c.name AS currency,
       pm.status_name AS payment_status
FROM orders o
JOIN users u ON o.user_id = u.id
JOIN order_statuses s ON o.status_id = s.id
JOIN order_items oi ON o.id = oi.order_id
JOIN currencies c ON o.currency_code = c.code
JOIN payments py ON py.order_id = o.id
JOIN payment_statuses pm ON py.status_id = pm.id
GROUP BY o.id, u.name, s.status_name, c.name, pm.status_name
ORDER BY o.created_at DESC;

-- Tech Teams: Order-to-payment integrity check
SELECT o.id AS order_id,
       COUNT(DISTINCT py.id) AS payment_count,
       SUM(py.amount) AS total_paid,
       SUM(oi.quantity * oi.unit_price) AS expected_total
FROM orders o
LEFT JOIN payments py ON o.id = py.order_id
JOIN order_items oi ON o.id = oi.order_id
GROUP BY o.id
HAVING total_paid <> expected_total;

