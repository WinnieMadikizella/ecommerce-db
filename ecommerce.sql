-- E-commerce Store Relational Database
-- Full-featured schema with keys, constraints, and relationships

DROP DATABASE IF EXISTS ecommerce_store;

CREATE DATABASE ecommerce_store
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
  
USE ecommerce_store;

-- REFERENCE / LOOKUP TABLES
-- Order statuses (lookup) – helps avoid fragile ENUMs
CREATE TABLE order_statuses (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  code         VARCHAR(40) NOT NULL UNIQUE,    -- e.g., PENDING, PAID, SHIPPED, DELIVERED, CANCELLED, REFUNDED
  description  VARCHAR(255) NULL,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

-- user roles (simple one-to-many to users)
CREATE TABLE roles (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(50) NOT NULL UNIQUE,     -- e.g., CUSTOMER, ADMIN
  PRIMARY KEY (id)
) ENGINE=InnoDB;

-- country codes
CREATE TABLE countries (
  code        CHAR(2) NOT NULL,                -- e.g., 'US', 'KE'
  name        VARCHAR(100) NOT NULL,
  PRIMARY KEY (code),
  UNIQUE KEY uk_countries_name (name)
) ENGINE=InnoDB;

-- Seed a few common statuses and countries
INSERT IGNORE INTO order_statuses (id, code, description) VALUES
  (1,'PENDING','Awaiting payment'),
  (2,'PAID','Payment received'),
  (3,'SHIPPED','Order shipped'),
  (4,'DELIVERED','Delivered to customer'),
  (5,'CANCELLED','Order cancelled'),
  (6,'REFUNDED','Order refunded');
INSERT IGNORE INTO countries (code,name) VALUES ('US','United States'),('KE','Kenya'),('GB','United Kingdom');

-- USERS & PROFILES 
CREATE TABLE users (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  email            VARCHAR(255) NOT NULL,
  password_hash    VARCHAR(255) NOT NULL,
  role_id          BIGINT UNSIGNED NULL,
  is_active        TINYINT(1) NOT NULL DEFAULT 1,
  created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_email (email),
  KEY idx_users_role_id (role_id),
  CONSTRAINT fk_users_role
    FOREIGN KEY (role_id) REFERENCES roles(id)
    ON UPDATE RESTRICT ON DELETE SET NULL
) ENGINE=InnoDB;

-- One-to-One relationship: each user has exactly one profile row
CREATE TABLE customer_profiles (
  user_id        BIGINT UNSIGNED NOT NULL,      -- PK is also FK -> strict 1:1
  first_name     VARCHAR(100) NOT NULL,
  last_name      VARCHAR(100) NOT NULL,
  phone          VARCHAR(30) NULL,
  date_of_birth  DATE NULL,
  PRIMARY KEY (user_id),
  UNIQUE KEY uk_profiles_phone (phone),
  CONSTRAINT fk_profiles_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
 
-- Addresses belonging to users; orders will reference these
CREATE TABLE addresses (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id        BIGINT UNSIGNED NOT NULL,
  label          VARCHAR(100) NULL,             -- e.g., "Home", "Office"
  line1          VARCHAR(255) NOT NULL,
  line2          VARCHAR(255) NULL,
  city           VARCHAR(100) NOT NULL,
  state          VARCHAR(100) NULL,
  postal_code    VARCHAR(30) NULL,
  country_code   CHAR(2) NOT NULL,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_addresses_user_id (user_id),
  KEY idx_addresses_country (country_code),
  CONSTRAINT fk_addresses_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_addresses_country
    FOREIGN KEY (country_code) REFERENCES countries(code)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CATALOG: PRODUCTS, VARIANTS, CATEGORIES, TAGS
-- Hierarchical categories (self-referencing for tree/parent-child)
CREATE TABLE categories (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(150) NOT NULL,
  slug          VARCHAR(180) NOT NULL UNIQUE,
  parent_id     BIGINT UNSIGNED NULL,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_categories_name (name),
  KEY idx_categories_parent (parent_id),
  CONSTRAINT fk_categories_parent
    FOREIGN KEY (parent_id) REFERENCES categories(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- Simple tags
CREATE TABLE tags (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(100) NOT NULL UNIQUE,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

-- Core product info (no SKU/price here; those live on variants)
CREATE TABLE products (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name           VARCHAR(255) NOT NULL,
  slug           VARCHAR(255) NOT NULL UNIQUE,
  description    TEXT NULL,
  brand          VARCHAR(120) NULL,
  is_active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  FULLTEXT KEY ft_products_name_desc (name, description)  -- enables simple search
) ENGINE=InnoDB;

-- One-to-One: details per product (example of strict one-to-one)
CREATE TABLE product_details (
  product_id        BIGINT UNSIGNED NOT NULL,    -- PK=FK
  weight_grams      INT UNSIGNED NULL,
  length_cm         DECIMAL(6,2) NULL,
  width_cm          DECIMAL(6,2) NULL,
  height_cm         DECIMAL(6,2) NULL,
  warranty_months   INT UNSIGNED NULL,
  PRIMARY KEY (product_id),
  CONSTRAINT fk_details_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CHECK (weight_grams IS NULL OR weight_grams >= 0),
  CHECK (warranty_months IS NULL OR warranty_months >= 0)
) ENGINE=InnoDB;

-- Variants hold sellable SKUs with price & stock (one-to-many from products)
CREATE TABLE product_variants (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id       BIGINT UNSIGNED NOT NULL,
  sku              VARCHAR(100) NOT NULL,
  currency_code    CHAR(3) NOT NULL DEFAULT 'USD',
  price            DECIMAL(10,2) NOT NULL,
  compare_at_price DECIMAL(10,2) NULL,
  stock_qty        INT NOT NULL DEFAULT 0,
  attributes       JSON NULL,                   -- e.g., {"color":"Red","size":"M"}
  is_active        TINYINT(1) NOT NULL DEFAULT 1,
  created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_variants_sku (sku),
  KEY idx_variants_product_id (product_id),
  CONSTRAINT fk_variants_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CHECK (price >= 0),
  CHECK (compare_at_price IS NULL OR compare_at_price >= 0),
  CHECK (stock_qty >= 0)
) ENGINE=InnoDB;

-- Product images (one-to-many)
CREATE TABLE product_images (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id    BIGINT UNSIGNED NOT NULL,
  url           VARCHAR(500) NOT NULL,
  alt_text      VARCHAR(255) NULL,
  position      INT UNSIGNED NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  KEY idx_images_product_id (product_id),
  CONSTRAINT fk_images_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- Many-to-many: products <-> categories
CREATE TABLE product_categories (
  product_id    BIGINT UNSIGNED NOT NULL,
  category_id   BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, category_id),
  KEY idx_pc_category (category_id),
  CONSTRAINT fk_pc_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pc_category
    FOREIGN KEY (category_id) REFERENCES categories(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Many-to-many: products <-> tags
CREATE TABLE product_tags (
  product_id    BIGINT UNSIGNED NOT NULL,
  tag_id        BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, tag_id),
  KEY idx_pt_tag (tag_id),
  CONSTRAINT fk_pt_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pt_tag
    FOREIGN KEY (tag_id) REFERENCES tags(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CARTS (pre-order)

CREATE TABLE carts (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id       BIGINT UNSIGNED NOT NULL,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_carts_user (user_id),            -- 1 active cart per user (simple rule)
  KEY idx_carts_user (user_id),
  CONSTRAINT fk_carts_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE cart_items (
  cart_id            BIGINT UNSIGNED NOT NULL,
  product_variant_id BIGINT UNSIGNED NOT NULL,
  quantity           INT NOT NULL DEFAULT 1,
  added_at           TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (cart_id, product_variant_id),
  KEY idx_ci_variant (product_variant_id),
  CONSTRAINT fk_ci_cart
    FOREIGN KEY (cart_id) REFERENCES carts(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ci_variant
    FOREIGN KEY (product_variant_id) REFERENCES product_variants(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CHECK (quantity > 0)
) ENGINE=InnoDB;

-- ORDERS, ORDER ITEMS, PAYMENTS, SHIPMENTS

CREATE TABLE orders (
  id                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_number         VARCHAR(50) NOT NULL,               -- human-friendly order no.
  user_id              BIGINT UNSIGNED NOT NULL,
  status_id            BIGINT UNSIGNED NOT NULL DEFAULT 1, -- default PENDING
  currency_code        CHAR(3) NOT NULL DEFAULT 'USD',
  subtotal_amount      DECIMAL(12,2) NOT NULL DEFAULT 0,
  shipping_amount      DECIMAL(12,2) NOT NULL DEFAULT 0,
  tax_amount           DECIMAL(12,2) NOT NULL DEFAULT 0,
  discount_amount      DECIMAL(12,2) NOT NULL DEFAULT 0,
  total_amount         DECIMAL(12,2) GENERATED ALWAYS AS 
                        (subtotal_amount + shipping_amount + tax_amount - discount_amount) STORED,
  shipping_address_id  BIGINT UNSIGNED NULL,
  billing_address_id   BIGINT UNSIGNED NULL,
  placed_at            DATETIME NULL,
  created_at           TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at           TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_orders_order_number (order_number),
  KEY idx_orders_user_id (user_id),
  KEY idx_orders_status_id (status_id),
  KEY idx_orders_shipping_addr (shipping_address_id),
  KEY idx_orders_billing_addr (billing_address_id),
  CONSTRAINT fk_orders_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_orders_status
    FOREIGN KEY (status_id) REFERENCES order_statuses(id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_orders_shipping_address
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_orders_billing_address
    FOREIGN KEY (billing_address_id) REFERENCES addresses(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CHECK (subtotal_amount >= 0 AND shipping_amount >= 0 AND tax_amount >= 0 AND discount_amount >= 0)
) ENGINE=InnoDB;

CREATE TABLE order_items (
  order_id            BIGINT UNSIGNED NOT NULL,
  product_variant_id  BIGINT UNSIGNED NOT NULL,
  quantity            INT NOT NULL,
  unit_price          DECIMAL(10,2) NOT NULL,   -- copied from variant at time of purchase
  line_total          DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
  PRIMARY KEY (order_id, product_variant_id),
  KEY idx_oi_variant (product_variant_id),
  CONSTRAINT fk_oi_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_oi_variant
    FOREIGN KEY (product_variant_id) REFERENCES product_variants(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CHECK (quantity > 0),
  CHECK (unit_price >= 0)
) ENGINE=InnoDB;

-- Payments: one-to-many to orders (allows split payments/refunds)
CREATE TABLE payments (
  id                     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id               BIGINT UNSIGNED NOT NULL,
  amount                 DECIMAL(12,2) NOT NULL,
  currency_code          CHAR(3) NOT NULL DEFAULT 'USD',
  method                 VARCHAR(60) NOT NULL,             -- e.g., 'CARD','MPESA','PAYPAL'
  status                 VARCHAR(40) NOT NULL,             -- e.g., 'AUTHORIZED','CAPTURED','REFUNDED','FAILED'
  transaction_reference  VARCHAR(100) NULL UNIQUE,
  paid_at                DATETIME NULL,
  created_at             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_payments_order_id (order_id),
  CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CHECK (amount >= 0)
) ENGINE=InnoDB;

-- Shipments: one-to-many to orders
CREATE TABLE shipments (
  id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id          BIGINT UNSIGNED NOT NULL,
  carrier           VARCHAR(80) NOT NULL,         -- e.g., 'DHL','UPS'
  tracking_number   VARCHAR(120) NULL UNIQUE,
  shipped_at        DATETIME NULL,
  delivered_at      DATETIME NULL,
  created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_shipments_order_id (order_id),
  CONSTRAINT fk_shipments_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- INVENTORY AUDIT 

CREATE TABLE inventory_transactions (
  id                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_variant_id   BIGINT UNSIGNED NOT NULL,
  change_qty           INT NOT NULL,                  -- can be positive or negative
  reason               VARCHAR(120) NOT NULL,         -- e.g., 'ORDER_PLACED','ORDER_CANCELLED','MANUAL_ADJUST','RECEIVED_STOCK'
  reference_order_id   BIGINT UNSIGNED NULL,
  occurred_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_it_variant (product_variant_id),
  KEY idx_it_ref_order (reference_order_id),
  CONSTRAINT fk_it_variant
    FOREIGN KEY (product_variant_id) REFERENCES product_variants(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_it_order
    FOREIGN KEY (reference_order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- Trigger example: decrement/increment stock when order_items change (simplified)
-- NOTE: This is a minimal demo; real systems handle backorders, reservations, etc.

DELIMITER $$
CREATE TRIGGER trg_after_order_item_insert
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
  UPDATE product_variants
  SET stock_qty = stock_qty - NEW.quantity
  WHERE id = NEW.product_variant_id;
  
  INSERT INTO inventory_transactions (product_variant_id, change_qty, reason, reference_order_id, occurred_at)
  VALUES (NEW.product_variant_id, -NEW.quantity, 'ORDER_PLACED', NEW.order_id, NOW());
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER trg_after_order_item_delete
AFTER DELETE ON order_items
FOR EACH ROW
BEGIN
  UPDATE product_variants
  SET stock_qty = stock_qty + OLD.quantity
  WHERE id = OLD.product_variant_id;

  INSERT INTO inventory_transactions (product_variant_id, change_qty, reason, reference_order_id, occurred_at)
  VALUES (OLD.product_variant_id, OLD.quantity, 'ORDER_ITEM_REMOVED', OLD.order_id, NOW());
END$$
DELIMITER ;

-- SANE DEFAULTS / DEMO ROWS (optional)

INSERT IGNORE INTO roles (id, name) VALUES (1,'CUSTOMER'), (2,'ADMIN');

-- Demo user + profile (password hash is placeholder text)
INSERT IGNORE INTO users (id, email, password_hash, role_id) VALUES
  (1, 'demo@shop.test', '$2y$12$examplehashONLY', 1);
INSERT IGNORE INTO customer_profiles (user_id, first_name, last_name, phone) VALUES
  (1, 'Demo', 'User', '+254700000000');

-- A couple of categories/tags/products to show relationships
INSERT IGNORE INTO categories (id,name,slug,parent_id) VALUES
  (1,'Electronics','electronics',NULL),
  (2,'Phones','phones',1);
INSERT IGNORE INTO tags (id,name) VALUES (1,'New'),(2,'Sale');

INSERT IGNORE INTO products (id,name,slug,description,brand) VALUES
  (1,'Acme SmartPhone X','acme-smartphone-x','A powerful smartphone.','Acme');

INSERT IGNORE INTO product_details (product_id,weight_grams,length_cm,width_cm,height_cm,warranty_months) VALUES
  (1, 180, 15.1, 7.3, 0.8, 24);

INSERT IGNORE INTO product_variants (id,product_id,sku,currency_code,price,compare_at_price,stock_qty,attributes) VALUES
  (1,1,'ACMEX-BLK-128','USD',699.00,749.00,50, JSON_OBJECT('color','Black','storage','128GB')),
  (2,1,'ACMEX-BLU-256','USD',799.00, NULL, 25, JSON_OBJECT('color','Blue','storage','256GB'));

INSERT IGNORE INTO product_images (id,product_id,url,alt_text,position) VALUES
  (1,1,'https://example.com/images/acme-x-front.jpg','Front view',1);

INSERT IGNORE INTO product_categories (product_id,category_id) VALUES (1,2);
INSERT IGNORE INTO product_tags (product_id,tag_id) VALUES (1,1);

INSERT IGNORE INTO addresses (id,user_id,label,line1,city,country_code) VALUES
  (1,1,'Home','123 Kijiji Lane','Nairobi','KE');

INSERT IGNORE INTO carts (id,user_id) VALUES (1,1);
INSERT IGNORE INTO cart_items (cart_id,product_variant_id,quantity) VALUES (1,1,1);

-- Example order to show links; values for amounts are computed where generated
INSERT IGNORE INTO orders (id,order_number,user_id,status_id,currency_code,subtotal_amount,shipping_amount,tax_amount,discount_amount,shipping_address_id,billing_address_id,placed_at)
VALUES (1,'ORD-10001',1,2,'USD',699.00,10.00,0.00,0.00,1,1,NOW());

INSERT IGNORE INTO order_items (order_id,product_variant_id,quantity,unit_price) VALUES
  (1,1,1,699.00);

INSERT IGNORE INTO payments (id,order_id,amount,currency_code,method,status,transaction_reference,paid_at)
VALUES (1,1,709.00,'USD','CARD','CAPTURED','TXN-ABC-123',NOW());

INSERT IGNORE INTO shipments (id,order_id,carrier,tracking_number,shipped_at)
VALUES (1,1,'DHL','DHL123456789',NOW());


