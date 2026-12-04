-- Warehouse Operations Analytics
-- Step 1: create the database and tables (MySQL 8.0)

CREATE DATABASE IF NOT EXISTS warehouse_ops;
USE warehouse_ops;

DROP TABLE IF EXISTS customer_complaints;
DROP TABLE IF EXISTS inventory;
DROP TABLE IF EXISTS daily_productivity;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS associates;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS warehouses;

CREATE TABLE warehouses (
    warehouse_id    VARCHAR(10)  PRIMARY KEY,
    warehouse_name  VARCHAR(50)  NOT NULL,
    city            VARCHAR(30)  NOT NULL,
    state           VARCHAR(30)  NOT NULL,
    opened_year     INT
);

CREATE TABLE products (
    sku_id          VARCHAR(10)  PRIMARY KEY,
    product_name    VARCHAR(100) NOT NULL,
    category        VARCHAR(50)  NOT NULL,
    unit_price      DECIMAL(10,2) NOT NULL
);

CREATE TABLE associates (
    associate_id    VARCHAR(10)  PRIMARY KEY,
    warehouse_id    VARCHAR(10)  NOT NULL,
    role            VARCHAR(20)  NOT NULL,
    shift           VARCHAR(10)  NOT NULL,
    hire_date       DATE         NOT NULL,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
);

CREATE TABLE orders (
    order_id         VARCHAR(12)  PRIMARY KEY,
    warehouse_id     VARCHAR(10)  NOT NULL,
    order_datetime   DATETIME     NOT NULL,
    sku_id           VARCHAR(10)  NOT NULL,
    quantity         INT          NOT NULL,
    priority         VARCHAR(10)  NOT NULL,
    promised_ship_by DATETIME     NOT NULL,
    picked_at        DATETIME,
    packed_at        DATETIME,
    shipped_at       DATETIME,
    order_status     VARCHAR(15)  NOT NULL,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    FOREIGN KEY (sku_id) REFERENCES products(sku_id)
);

CREATE TABLE daily_productivity (
    record_date      DATE         NOT NULL,
    associate_id     VARCHAR(10)  NOT NULL,
    hours_worked     DECIMAL(4,2) NOT NULL,
    units_processed  INT          NOT NULL,
    errors           INT          NOT NULL,
    PRIMARY KEY (record_date, associate_id),
    FOREIGN KEY (associate_id) REFERENCES associates(associate_id)
);

CREATE TABLE inventory (
    warehouse_id     VARCHAR(10)  NOT NULL,
    sku_id           VARCHAR(10)  NOT NULL,
    system_qty       INT          NOT NULL,
    physical_qty     INT          NOT NULL,
    reorder_point    INT          NOT NULL,
    last_count_date  DATE,
    PRIMARY KEY (warehouse_id, sku_id),
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id),
    FOREIGN KEY (sku_id) REFERENCES products(sku_id)
);

CREATE TABLE customer_complaints (
    complaint_id      VARCHAR(10)  PRIMARY KEY,
    order_id          VARCHAR(12)  NOT NULL,
    complaint_date    DATE         NOT NULL,
    issue_type        VARCHAR(30)  NOT NULL,
    resolution        VARCHAR(30)  NOT NULL,
    concession_amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- indexes for the columns used most in joins and filters
CREATE INDEX idx_orders_date ON orders (order_datetime);
CREATE INDEX idx_orders_warehouse ON orders (warehouse_id);
CREATE INDEX idx_productivity_associate ON daily_productivity (associate_id);
