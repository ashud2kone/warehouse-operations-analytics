![Warehouse Operations Analytics](images/banner.png)

# Warehouse Operations Analytics

![Python](https://img.shields.io/badge/Python-pandas%20%7C%20matplotlib-3776AB?logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)
![Excel](https://img.shields.io/badge/Excel-Dashboard-217346?logo=microsoftexcel&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-Notebook-F37626?logo=jupyter&logoColor=white)

An end-to-end analysis of one year (2025) of operations data from three e-commerce fulfillment warehouses in **Hyderabad, Bengaluru and Pune**. The project covers the full analyst workflow: cleaning messy raw exports in Python, loading them into MySQL and answering business questions with SQL, building an interactive Excel dashboard, and digging into the root causes in a Jupyter notebook.

**Scale:** 42,479 orders | 20,643 associate shifts | 357 inventory records | 1,006 customer complaints

---

## Contents
- [Business problem](#business-problem)
- [Key findings](#key-findings)
- [Recommendations](#recommendations)
- [Dashboard](#dashboard)
- [Analysis highlights](#analysis-highlights)
- [Dataset](#dataset)
- [Data cleaning](#data-cleaning)
- [SQL analysis](#sql-analysis)
- [Repository structure](#repository-structure)
- [How to run](#how-to-run)

---

## Business problem

The operations team missed delivery promises during the October festive sale and customer complaints went up. The head of operations wants to know:

1. How much volume does each warehouse handle, and when are the peaks?
2. Are orders leaving on time (target: **95%** shipped by the promised time)? If not, where is the delay?
3. How productive is the workforce, and does staffing explain the delays?
4. How healthy is inventory: are records accurate, and are fast movers in stock?
5. What do customers complain about, and how much do refunds and replacements cost?

---

## Key findings

| Area | Finding |
|---|---|
| Overall | 41,424 orders shipped, Rs 4.54 crore revenue, **95.2%** on time, 6.1 hours average from order to dispatch |
| On-time shipping | **Pune shipped only 90.9% on time**, the only site below target. Hyderabad 95.7%, Bengaluru 97.3% |
| Peak season | The on-time rate fell to **88.8% in October** (Pune 79.2%) as shipped orders jumped 33% over September |
| Bottleneck | Orders at Pune wait **6.5 hours** before picking starts, compared with 2.5 hours at Bengaluru. Packing and dispatch times are the same at every site |
| Workforce | New associates (first 90 days) are about **28% slower** and make **2.5x more errors**. They were **33% of Pune's hours** in Oct to Nov, compared with about 11% at the other sites |
| Growth | Pune's order volume grew **65%** from the first half to the second half of the year, the other sites about 25% |
| Customers | Late orders get a complaint **13.8%** of the time, compared with 1.9% for on-time orders (about **7x**) |
| Cost | Wrong, missing and damaged items make up **95%** of Rs 7.4 lakh in concession cost |
| Inventory | Pune inventory accuracy is 94.2% (Bengaluru 99.1%). 20 SKUs drive 70% of units, and 8 of these A-item locations are below reorder point |

## Recommendations

1. **Add pick capacity at Pune for sale periods.** Plan staffing from the expected daily order volume and schedule extra pickers for the 19:00 to 22:00 order peak.
2. **Hire peak staff earlier.** Bring seasonal associates in by August so they are past the 90-day learning period before October, and pair each one with an experienced buddy.
3. **Track on-time shipping as a customer metric.** Alert the site lead when the daily on-time rate falls below 90%, since late orders drive complaints.
4. **Reduce picking errors.** Add a scan check at packing for A-class items and review packaging for Electronics and Home & Kitchen.
5. **Count fast movers more often.** Weekly cycle counts for the 20 A-class SKUs, and reorder the 8 A-item locations that are below reorder point.

---

## Dashboard

### Excel dashboard
Interactive one-page dashboard with drop-down filters for warehouse and order priority. All numbers are live formulas (`COUNTIFS`, `SUMIFS`, `AVERAGEIFS`, `INDEX/MATCH`, named ranges), so the KPI cards, charts and tables update when a filter changes.

![Excel dashboard](images/excel_dashboard.png)

File: [`excel/Warehouse_Operations_Dashboard.xlsx`](excel/Warehouse_Operations_Dashboard.xlsx)

---

## Analysis highlights

Full analysis: [`notebooks/02_exploratory_analysis.ipynb`](notebooks/02_exploratory_analysis.ipynb)

**On-time rate drops at every site in October, and Pune drops the most**

![On-time rate by month](images/on_time_by_month.png)

**The delay happens before picking starts, which points to pick capacity**

![Cycle time breakdown](images/cycle_time_breakdown.png)

**New associates are slower and make more mistakes**

![New vs experienced associates](images/new_vs_experienced.png)

**Late orders lead to complaints**

![Complaint rate late vs on time](images/complaints_late_vs_on_time.png)

<details>
<summary>More charts</summary>

![Monthly orders](images/monthly_orders.png)
![Orders by hour and weekday](images/orders_heatmap.png)
![ABC analysis](images/abc_analysis.png)

</details>

---

## Dataset

Seven related tables. Full column descriptions are in [`data/data_dictionary.md`](data/data_dictionary.md).

```mermaid
erDiagram
    WAREHOUSES ||--o{ ORDERS : fulfills
    WAREHOUSES ||--o{ ASSOCIATES : employs
    WAREHOUSES ||--o{ INVENTORY : stores
    PRODUCTS ||--o{ ORDERS : "ordered as"
    PRODUCTS ||--o{ INVENTORY : "stocked as"
    ASSOCIATES ||--o{ DAILY_PRODUCTIVITY : logs
    ORDERS ||--o| CUSTOMER_COMPLAINTS : receives

    ORDERS {
        varchar order_id PK
        varchar warehouse_id FK
        varchar sku_id FK
        datetime order_datetime
        varchar priority
        datetime promised_ship_by
        datetime picked_at
        datetime packed_at
        datetime shipped_at
        varchar order_status
    }
    DAILY_PRODUCTIVITY {
        date record_date PK
        varchar associate_id PK
        decimal hours_worked
        int units_processed
        int errors
    }
    CUSTOMER_COMPLAINTS {
        varchar complaint_id PK
        varchar order_id FK
        varchar issue_type
        varchar resolution
        decimal concession_amount
    }
    INVENTORY {
        varchar warehouse_id PK
        varchar sku_id PK
        int system_qty
        int physical_qty
        int reorder_point
    }
```

**Note on the data:** real warehouse data is confidential, so this dataset is simulated. It is built to behave like a real fulfillment operation (sale-day peaks, a pick, pack and ship flow, staffing levels, a learning curve for new hires, cycle counts) and the raw files include the kind of problems found in real system exports.

---

## Data cleaning

Notebook: [`notebooks/01_data_cleaning.ipynb`](notebooks/01_data_cleaning.ipynb)

| Table | Problem found | Fix |
|---|---|---|
| orders | 347 duplicate rows | Removed |
| orders | Warehouse codes like `wh01` and ` WH02` | Trimmed and upper-cased |
| orders | Priority written 6 ways (`Exp`, `STANDARD`, `Std` ...) | Mapped to Express / Standard |
| orders | 1.5% of dates in `DD-MM-YYYY` format | Parsed both formats separately |
| orders | Quantity of 0 or less, missing ship times, ship time before order time | Removed (175 rows) |
| daily_productivity | 156 duplicates, hours like 85 instead of 8.5 | Removed |
| daily_productivity | Blank error counts | Filled with 0 |
| inventory | Lower-case SKU ids, negative counts, missing reorder points | Fixed, removed, filled with the SKU median |
| customer_complaints | Amounts stored as text (`₹1,299.00`), issue type spelling variants, complaints with no order | Converted, standardised, removed |

Result: 98.8% of order rows kept, and every table passes key, range and relationship checks ([`sql/03_data_checks.sql`](sql/03_data_checks.sql)).

---

## SQL analysis

Scripts run in order in MySQL 8.0:

| File | Purpose |
|---|---|
| [`01_create_tables.sql`](sql/01_create_tables.sql) | Database, 7 tables with primary and foreign keys, indexes |
| [`02_load_data.sql`](sql/02_load_data.sql) | Loads the clean CSV files with `LOAD DATA` |
| [`03_data_checks.sql`](sql/03_data_checks.sql) | Row counts, nulls, timestamp order and relationship checks |
| [`04_business_questions.sql`](sql/04_business_questions.sql) | 20 business questions in 5 sections |

Techniques used: joins, `GROUP BY` and `HAVING`, `CASE WHEN`, a view, CTEs, and window functions (`LAG`, `RANK`, running `SUM`).

Example: on-time rate by warehouse against the 95% target

```sql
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
```

| warehouse_id | shipped_orders | on_time_orders | on_time_pct | target_status |
|---|---|---|---|---|
| WH03 (Pune) | 8,915 | 8,102 | 90.9 | Below target |
| WH01 (Hyderabad) | 18,317 | 17,538 | 95.7 | Met target |
| WH02 (Bengaluru) | 14,192 | 13,802 | 97.3 | Met target |

---

## Repository structure

```
warehouse-operations-analytics/
├── data/
│   ├── raw/                     # original exports with data quality problems
│   ├── clean/                   # cleaned tables used by SQL, Excel and Python
│   └── data_dictionary.md
├── notebooks/
│   ├── 01_data_cleaning.ipynb
│   └── 02_exploratory_analysis.ipynb
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_load_data.sql
│   ├── 03_data_checks.sql
│   └── 04_business_questions.sql
├── excel/
│   └── Warehouse_Operations_Dashboard.xlsx
├── images/                      # charts and dashboard screenshots used in this README
├── requirements.txt
└── README.md
```

---

## How to run

**Python**

```bash
git clone https://github.com/ashud2kone/warehouse-operations-analytics.git
cd warehouse-operations-analytics
pip install -r requirements.txt
jupyter notebook
```
Run `01_data_cleaning.ipynb` first (it writes `data/clean/`), then `02_exploratory_analysis.ipynb`.

**MySQL**

1. Open MySQL Workbench and run `sql/01_create_tables.sql`.
2. In `sql/02_load_data.sql`, change the folder path to where you cloned the repo, then run it. (Local file loading must be on; the steps are in the file.)
3. Run `sql/03_data_checks.sql`, then the queries in `sql/04_business_questions.sql`.

**Excel**

Open `excel/Warehouse_Operations_Dashboard.xlsx`, click **Enable Editing**, and use the drop-downs at the top of the Dashboard sheet.

---

## Author

**Ashutosh Dubey**, Data Analyst
Hyderabad, India | ashutoshpvt30@gmail.com | [LinkedIn](https://www.linkedin.com/in/ashutosh-dubey18m2/) | [GitHub](https://github.com/ashud2kone)
