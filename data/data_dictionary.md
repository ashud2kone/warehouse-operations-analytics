# Data dictionary

Seven tables. Raw versions are in `data/raw/` (with data quality problems), clean versions are in `data/clean/`.

**About the data:** the dataset is simulated, because real warehouse data is confidential. It is modelled on a third-party logistics (3PL) company that runs three fulfillment warehouses. `orders` covers one large e-commerce client for 2025. `daily_productivity` comes from the labor tracking system and covers all outbound work at each site (all clients), so `units_processed` is much larger than the number of units in `orders`.

## warehouses (3 rows)
| Column | Type | Description |
|---|---|---|
| warehouse_id | text | Primary key (WH01, WH02, WH03) |
| warehouse_name | text | Site name |
| city | text | Hyderabad, Bengaluru or Pune |
| state | text | State |
| opened_year | integer | Year the site started operations |

## products (120 rows)
| Column | Type | Description |
|---|---|---|
| sku_id | text | Primary key |
| product_name | text | Product name |
| category | text | One of 6 categories |
| unit_price | number | Selling price in Indian rupees |

## associates (82 rows)
| Column | Type | Description |
|---|---|---|
| associate_id | text | Primary key |
| warehouse_id | text | Site the associate works at |
| role | text | Picker or Packer |
| shift | text | Day or Night |
| hire_date | date | Date of joining |

## orders (42,479 rows clean)
| Column | Type | Description |
|---|---|---|
| order_id | text | Primary key |
| warehouse_id | text | Site that fulfilled the order |
| order_datetime | datetime | When the customer placed the order |
| sku_id | text | Product ordered |
| quantity | integer | Units ordered |
| priority | text | Express (ship within 8 hours) or Standard (ship within 24 hours) |
| promised_ship_by | datetime | Latest time the order should leave the warehouse |
| picked_at | datetime | Item picked from the shelf (blank for cancelled orders) |
| packed_at | datetime | Order packed (blank for cancelled orders) |
| shipped_at | datetime | Order handed to the carrier (blank for cancelled orders) |
| order_status | text | Shipped or Cancelled |

## daily_productivity (20,643 rows clean)
| Column | Type | Description |
|---|---|---|
| record_date | date | Working day |
| associate_id | text | Associate |
| hours_worked | number | Hours worked that day |
| units_processed | integer | Units picked (pickers) or packed (packers) |
| errors | integer | Mistakes found by quality checks (wrong item, wrong quantity, damaged in handling) |

## inventory (357 rows clean)
Snapshot taken on 31 Dec 2025.

| Column | Type | Description |
|---|---|---|
| warehouse_id | text | Site |
| sku_id | text | Product |
| system_qty | integer | Units the warehouse system says are on the shelf |
| physical_qty | integer | Units found in the last cycle count |
| reorder_point | integer | Stock level that should trigger a new purchase order |
| last_count_date | date | Date of the last cycle count |

## customer_complaints (1,006 rows clean)
| Column | Type | Description |
|---|---|---|
| complaint_id | text | Primary key |
| order_id | text | Order the complaint is about |
| complaint_date | date | Date the customer raised the complaint |
| issue_type | text | Wrong Item, Missing Item, Damaged Item or Late Delivery |
| resolution | text | Refund, Replacement or Goodwill Credit |
| concession_amount | number | Amount given back to the customer in rupees |

## Metric definitions
| Metric | Definition |
|---|---|
| On-time rate | Shipped orders with `shipped_at <= promised_ship_by`, divided by all shipped orders. Target 95%. |
| Cycle time | Hours from `order_datetime` to `shipped_at` |
| UPH | `units_processed / hours_worked` |
| Errors per 1,000 units | `errors / units_processed * 1000` |
| Inventory accuracy | Share of SKU locations where `system_qty = physical_qty` |
| Complaint rate | Complaints divided by shipped orders |
| Concession cost | Sum of `concession_amount` |
| New associate | Working day falls within the first 90 days after `hire_date` |
