-- Warehouse Operations Analytics
-- Step 2: load the clean CSV files into the tables
--
-- Before running:
-- 1. Change the folder path in each LOAD DATA line to where you saved this repo.
--    Use forward slashes, for example C:/Users/you/Documents/warehouse-operations-analytics
-- 2. Allow local file loading. In MySQL Workbench: edit the connection, go to
--    Advanced > Others and add OPT_LOCAL_INFILE=1. Then run the line below once.

SET GLOBAL local_infile = 1;
USE warehouse_ops;

-- load order matters because of the foreign keys
LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/warehouses.csv'
INTO TABLE warehouses
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/products.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/associates.csv'
INTO TABLE associates
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- cancelled orders have empty pick/pack/ship times, so they are read into
-- variables first and saved as NULL instead of an empty string
LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, warehouse_id, order_datetime, sku_id, quantity, priority, promised_ship_by,
 @picked_at, @packed_at, @shipped_at, order_status)
SET picked_at  = NULLIF(@picked_at, ''),
    packed_at  = NULLIF(@packed_at, ''),
    shipped_at = NULLIF(@shipped_at, '');

LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/daily_productivity.csv'
INTO TABLE daily_productivity
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/inventory.csv'
INTO TABLE inventory
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/projects/warehouse-operations-analytics/data/clean/customer_complaints.csv'
INTO TABLE customer_complaints
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;
