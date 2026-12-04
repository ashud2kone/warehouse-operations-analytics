-- Warehouse Operations Analytics
-- Step 3: quick checks after loading, before any analysis

USE warehouse_ops;

-- 1. Row count of every table (should match the clean CSV files)
SELECT 'warehouses' AS table_name, COUNT(*) AS row_count FROM warehouses
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'associates', COUNT(*) FROM associates
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'daily_productivity', COUNT(*) FROM daily_productivity
UNION ALL SELECT 'inventory', COUNT(*) FROM inventory
UNION ALL SELECT 'customer_complaints', COUNT(*) FROM customer_complaints;

-- 2. Date range of the order data
SELECT
    MIN(order_datetime) AS first_order,
    MAX(order_datetime) AS last_order
FROM orders;

-- 3. Order status split, and missing timestamps for each status
--    (cancelled orders should have no ship time, shipped orders always should)
SELECT
    order_status,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN shipped_at IS NULL THEN 1 ELSE 0 END) AS missing_ship_time
FROM orders
GROUP BY order_status;

-- 4. Values that should only have a few options
SELECT priority, COUNT(*) AS total_orders FROM orders GROUP BY priority;
SELECT issue_type, COUNT(*) AS complaints FROM customer_complaints GROUP BY issue_type;

-- 5. Timestamps in the wrong order (expected result: 0)
SELECT COUNT(*) AS wrong_sequence
FROM orders
WHERE picked_at < order_datetime
   OR packed_at < picked_at
   OR shipped_at < packed_at;

-- 6. Complaints that do not link to a shipped order (expected result: 0)
SELECT COUNT(*) AS unlinked_complaints
FROM customer_complaints c
LEFT JOIN orders o ON c.order_id = o.order_id
WHERE o.order_id IS NULL OR o.order_status <> 'Shipped';

-- 7. Hours and units within a sensible range
SELECT
    MIN(hours_worked) AS min_hours,
    MAX(hours_worked) AS max_hours,
    MIN(units_processed) AS min_units,
    MAX(units_processed) AS max_units
FROM daily_productivity;
