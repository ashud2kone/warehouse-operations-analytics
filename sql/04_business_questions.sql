-- Warehouse Operations Analytics
-- Step 4: business questions
--
-- Sections
--   A. Order volume
--   B. Fulfillment speed and on-time shipping
--   C. Workforce productivity
--   D. Inventory health
--   E. Customer complaints and concession cost

USE warehouse_ops;

-- View used by most queries: one row per shipped order, with order value,
-- total cycle time in hours and an on-time flag (1 = shipped by the promised time)
CREATE OR REPLACE VIEW vw_shipped_orders AS
SELECT
    o.order_id,
    o.warehouse_id,
    o.order_datetime,
    o.sku_id,
    p.category,
    o.quantity,
    o.quantity * p.unit_price AS order_value,
    o.priority,
    o.promised_ship_by,
    o.picked_at,
    o.packed_at,
    o.shipped_at,
    TIMESTAMPDIFF(MINUTE, o.order_datetime, o.shipped_at) / 60.0 AS cycle_hours,
    CASE WHEN o.shipped_at <= o.promised_ship_by THEN 1 ELSE 0 END AS is_on_time
FROM orders o
JOIN products p ON o.sku_id = p.sku_id
WHERE o.order_status = 'Shipped';


-- =========================================================
-- A. ORDER VOLUME
-- =========================================================

-- Q1. How many orders, units and how much revenue did each warehouse ship?
SELECT
    w.warehouse_name,
    COUNT(*) AS shipped_orders,
    SUM(v.quantity) AS units_shipped,
    ROUND(SUM(v.order_value), 0) AS revenue,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM vw_shipped_orders), 1) AS pct_of_orders
FROM vw_shipped_orders v
JOIN warehouses w ON v.warehouse_id = w.warehouse_id
GROUP BY w.warehouse_name
ORDER BY shipped_orders DESC;


-- Q2. How did order volume change month to month? (all orders placed, incl. cancelled)
WITH monthly AS (
    SELECT
        DATE_FORMAT(order_datetime, '%Y-%m') AS order_month,
        COUNT(*) AS total_orders
    FROM orders
    GROUP BY order_month
)
SELECT
    order_month,
    total_orders,
    LAG(total_orders) OVER (ORDER BY order_month) AS previous_month,
    ROUND(100.0 * (total_orders - LAG(total_orders) OVER (ORDER BY order_month))
          / LAG(total_orders) OVER (ORDER BY order_month), 1) AS mom_change_pct
FROM monthly
ORDER BY order_month;


-- Q3. Which hours of the day bring in the most orders? (helps with shift planning)
SELECT
    HOUR(order_datetime) AS order_hour,
    COUNT(*) AS total_orders,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS pct_of_orders
FROM orders
GROUP BY order_hour
ORDER BY total_orders DESC
LIMIT 5;


-- Q4. Top 10 products by units shipped
SELECT
    p.sku_id,
    p.product_name,
    p.category,
    SUM(v.quantity) AS units_shipped,
    ROUND(SUM(v.order_value), 0) AS revenue
FROM vw_shipped_orders v
JOIN products p ON v.sku_id = p.sku_id
GROUP BY p.sku_id, p.product_name, p.category
ORDER BY units_shipped DESC
LIMIT 10;


-- Q5. Orders and revenue by product category
SELECT
    category,
    COUNT(*) AS shipped_orders,
    SUM(quantity) AS units_shipped,
    ROUND(SUM(order_value), 0) AS revenue,
    ROUND(SUM(order_value) / COUNT(*), 0) AS avg_order_value
FROM vw_shipped_orders
GROUP BY category
ORDER BY revenue DESC;


-- =========================================================
-- B. FULFILLMENT SPEED AND ON-TIME SHIPPING  (target: 95% on time)
-- =========================================================

-- Q6. On-time shipment rate by warehouse
SELECT
    warehouse_id,
    COUNT(*) AS shipped_orders,
    SUM(is_on_time) AS on_time_orders,
    ROUND(100.0 * SUM(is_on_time) / COUNT(*), 1) AS on_time_pct,
    CASE WHEN 100.0 * SUM(is_on_time) / COUNT(*) >= 95 THEN 'Met target'
         ELSE 'Below target' END AS target_status
FROM vw_shipped_orders
GROUP BY warehouse_id
ORDER BY on_time_pct;


-- Q7. Monthly on-time rate for each warehouse (one column per warehouse)
SELECT
    DATE_FORMAT(order_datetime, '%Y-%m') AS order_month,
    ROUND(100.0 * SUM(CASE WHEN warehouse_id = 'WH01' THEN is_on_time END)
          / SUM(CASE WHEN warehouse_id = 'WH01' THEN 1 END), 1) AS hyderabad_pct,
    ROUND(100.0 * SUM(CASE WHEN warehouse_id = 'WH02' THEN is_on_time END)
          / SUM(CASE WHEN warehouse_id = 'WH02' THEN 1 END), 1) AS bengaluru_pct,
    ROUND(100.0 * SUM(CASE WHEN warehouse_id = 'WH03' THEN is_on_time END)
          / SUM(CASE WHEN warehouse_id = 'WH03' THEN 1 END), 1) AS pune_pct,
    ROUND(100.0 * SUM(is_on_time) / COUNT(*), 1) AS overall_pct
FROM vw_shipped_orders
GROUP BY order_month
ORDER BY order_month;


-- Q8. Which warehouse-months missed the 95% target?
SELECT
    warehouse_id,
    DATE_FORMAT(order_datetime, '%Y-%m') AS order_month,
    COUNT(*) AS shipped_orders,
    ROUND(100.0 * SUM(is_on_time) / COUNT(*), 1) AS on_time_pct
FROM vw_shipped_orders
GROUP BY warehouse_id, order_month
HAVING 100.0 * SUM(is_on_time) / COUNT(*) < 95
ORDER BY on_time_pct;


-- Q9. Where does the time go? Average hours spent in each step, by warehouse
SELECT
    warehouse_id,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, order_datetime, picked_at)) / 60.0, 2) AS order_to_pick_hrs,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, picked_at, packed_at)) / 60.0, 2) AS pick_to_pack_hrs,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, packed_at, shipped_at)) / 60.0, 2) AS pack_to_ship_hrs,
    ROUND(AVG(cycle_hours), 2) AS total_cycle_hrs
FROM vw_shipped_orders
GROUP BY warehouse_id
ORDER BY total_cycle_hrs DESC;


-- Q10. Express vs Standard orders
SELECT
    priority,
    COUNT(*) AS shipped_orders,
    ROUND(AVG(cycle_hours), 2) AS avg_cycle_hrs,
    ROUND(100.0 * SUM(is_on_time) / COUNT(*), 1) AS on_time_pct
FROM vw_shipped_orders
GROUP BY priority;


-- =========================================================
-- C. WORKFORCE PRODUCTIVITY
-- UPH = units processed per hour worked
-- =========================================================

-- Q11. UPH and error rate by warehouse and role
SELECT
    a.warehouse_id,
    a.role,
    COUNT(DISTINCT a.associate_id) AS associates,
    ROUND(SUM(d.units_processed) / SUM(d.hours_worked), 1) AS uph,
    ROUND(1000.0 * SUM(d.errors) / SUM(d.units_processed), 2) AS errors_per_1000_units
FROM daily_productivity d
JOIN associates a ON d.associate_id = a.associate_id
GROUP BY a.warehouse_id, a.role
ORDER BY a.role, uph DESC;


-- Q12. Do new associates (first 90 days) perform differently?
SELECT
    a.role,
    CASE WHEN DATEDIFF(d.record_date, a.hire_date) < 90 THEN 'New (under 90 days)'
         ELSE 'Experienced' END AS tenure_group,
    ROUND(SUM(d.units_processed) / SUM(d.hours_worked), 1) AS uph,
    ROUND(1000.0 * SUM(d.errors) / SUM(d.units_processed), 2) AS errors_per_1000_units,
    SUM(d.hours_worked) AS hours_worked
FROM daily_productivity d
JOIN associates a ON d.associate_id = a.associate_id
GROUP BY a.role, tenure_group
ORDER BY a.role, tenure_group;


-- Q13. Share of Oct-Nov hours worked by new associates, per warehouse
SELECT
    a.warehouse_id,
    ROUND(100.0 * SUM(CASE WHEN DATEDIFF(d.record_date, a.hire_date) < 90
                           THEN d.hours_worked ELSE 0 END)
          / SUM(d.hours_worked), 1) AS new_associate_hours_pct
FROM daily_productivity d
JOIN associates a ON d.associate_id = a.associate_id
WHERE d.record_date BETWEEN '2025-10-01' AND '2025-11-30'
GROUP BY a.warehouse_id
ORDER BY new_associate_hours_pct DESC;


-- Q14. Top 3 pickers by UPH in each warehouse (at least 200 hours worked)
WITH picker_stats AS (
    SELECT
        a.warehouse_id,
        a.associate_id,
        SUM(d.hours_worked) AS hours_worked,
        ROUND(SUM(d.units_processed) / SUM(d.hours_worked), 1) AS uph
    FROM daily_productivity d
    JOIN associates a ON d.associate_id = a.associate_id
    WHERE a.role = 'Picker'
    GROUP BY a.warehouse_id, a.associate_id
    HAVING SUM(d.hours_worked) >= 200
),
ranked AS (
    SELECT
        warehouse_id,
        associate_id,
        hours_worked,
        uph,
        RANK() OVER (PARTITION BY warehouse_id ORDER BY uph DESC) AS uph_rank
    FROM picker_stats
)
SELECT *
FROM ranked
WHERE uph_rank <= 3
ORDER BY warehouse_id, uph_rank;


-- =========================================================
-- D. INVENTORY HEALTH (snapshot on 31 Dec 2025)
-- =========================================================

-- Q15. Inventory record accuracy: how often does the system count match the shelf?
SELECT
    warehouse_id,
    COUNT(*) AS sku_locations,
    SUM(CASE WHEN system_qty = physical_qty THEN 1 ELSE 0 END) AS matching,
    ROUND(100.0 * SUM(CASE WHEN system_qty = physical_qty THEN 1 ELSE 0 END) / COUNT(*), 1) AS accuracy_pct,
    SUM(ABS(system_qty - physical_qty)) AS units_mismatched
FROM inventory
GROUP BY warehouse_id
ORDER BY accuracy_pct;


-- Q16. Items that need reordering, with days of stock left at December demand
WITH december_demand AS (
    SELECT
        warehouse_id,
        sku_id,
        SUM(quantity) / 31.0 AS avg_daily_units
    FROM vw_shipped_orders
    WHERE order_datetime >= '2025-12-01'
    GROUP BY warehouse_id, sku_id
)
SELECT
    i.warehouse_id,
    i.sku_id,
    p.product_name,
    i.physical_qty,
    i.reorder_point,
    ROUND(COALESCE(dd.avg_daily_units, 0), 1) AS avg_daily_units,
    ROUND(i.physical_qty / dd.avg_daily_units, 1) AS days_of_stock_left,
    CASE WHEN i.physical_qty = 0 THEN 'Out of stock'
         ELSE 'Below reorder point' END AS stock_status
FROM inventory i
JOIN products p ON i.sku_id = p.sku_id
LEFT JOIN december_demand dd ON i.warehouse_id = dd.warehouse_id AND i.sku_id = dd.sku_id
WHERE i.physical_qty < i.reorder_point
ORDER BY i.physical_qty, avg_daily_units DESC;


-- Q17. ABC classification of SKUs by units shipped
--      A = SKUs that make up the first 70% of units, B = next 20%, C = last 10%
WITH sku_units AS (
    SELECT sku_id, SUM(quantity) AS units
    FROM vw_shipped_orders
    GROUP BY sku_id
),
running_total AS (
    SELECT
        sku_id,
        units,
        SUM(units) OVER (ORDER BY units DESC, sku_id) AS cumulative_units,
        SUM(units) OVER () AS total_units
    FROM sku_units
),
classified AS (
    SELECT
        sku_id,
        units,
        total_units,
        CASE WHEN 100.0 * cumulative_units / total_units <= 70 THEN 'A'
             WHEN 100.0 * cumulative_units / total_units <= 90 THEN 'B'
             ELSE 'C' END AS abc_class
    FROM running_total
)
SELECT
    abc_class,
    COUNT(*) AS sku_count,
    SUM(units) AS units_shipped,
    ROUND(100.0 * SUM(units) / MAX(total_units), 1) AS pct_of_units
FROM classified
GROUP BY abc_class
ORDER BY abc_class;


-- =========================================================
-- E. CUSTOMER COMPLAINTS AND CONCESSION COST
-- Concession = refund, free replacement or goodwill credit given to the customer
-- =========================================================

-- Q18. Complaint rate and concession cost by warehouse
SELECT
    v.warehouse_id,
    COUNT(DISTINCT v.order_id) AS shipped_orders,
    COUNT(c.complaint_id) AS complaints,
    ROUND(100.0 * COUNT(c.complaint_id) / COUNT(DISTINCT v.order_id), 2) AS complaint_rate_pct,
    ROUND(SUM(c.concession_amount), 0) AS concession_cost
FROM vw_shipped_orders v
LEFT JOIN customer_complaints c ON v.order_id = c.order_id
GROUP BY v.warehouse_id
ORDER BY complaint_rate_pct DESC;


-- Q19. What are customers complaining about, and what does each issue cost?
SELECT
    issue_type,
    COUNT(*) AS complaints,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_complaints), 1) AS pct_of_complaints,
    ROUND(SUM(concession_amount), 0) AS concession_cost,
    ROUND(AVG(concession_amount), 0) AS avg_cost_per_complaint
FROM customer_complaints
GROUP BY issue_type
ORDER BY concession_cost DESC;


-- Q20. Are late shipments more likely to get a complaint?
SELECT
    CASE WHEN v.is_on_time = 1 THEN 'Shipped on time' ELSE 'Shipped late' END AS shipment,
    COUNT(DISTINCT v.order_id) AS shipped_orders,
    COUNT(c.complaint_id) AS complaints,
    ROUND(100.0 * COUNT(c.complaint_id) / COUNT(DISTINCT v.order_id), 2) AS complaint_rate_pct
FROM vw_shipped_orders v
LEFT JOIN customer_complaints c ON v.order_id = c.order_id
GROUP BY shipment;
