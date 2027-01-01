# E-Commerce RFM & Cohort Retention Analysis

Customer lifetime analytics on 500k+ online retail transactions, built end to end in MySQL 8.0 and surfaced as an Excel reporting pack. The project answers two questions a retention team actually asks: how long do customers keep buying after their first order, and which customers deserve the next dollar of marketing spend.

## Business problem

The store acquires customers profitably but cannot tell whether revenue growth comes from new buyers or from existing ones. Without a cohort view, retention problems stay invisible for months. Without segmentation, every customer gets the same campaign, so the best buyers are discounted unnecessarily and the lapsing ones are never contacted.

This project delivers:
- A monthly cohort retention curve, Month 0 to Month 6, to separate acquisition effects from retention effects.
- An RFM segmentation that ranks every customer on recency, frequency and monetary value, then groups them into actionable tiers.
- A written playbook mapping each tier to a specific marketing action and a measurement plan.

## Dataset

UCI Machine Learning Repository, Online Retail Dataset (transactions of a UK-based non-store retailer, 01/12/2010 to 09/12/2011).

- Source: https://archive.ics.uci.edu/dataset/352/online+retail
- File: `Online Retail.xlsx`, export to CSV as `data/raw/online_retail.csv`
- ~541,000 rows, 8 columns: `InvoiceNo`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `UnitPrice`, `CustomerID`, `Country`

The raw file is not committed to this repository. Download it and place it in `data/raw/` as described above.

## SQL approach

| Step | File | What it does |
| --- | --- | --- |
| 1 | `sql/01_create_tables.sql` | Creates the `ecommerce_analytics` database and the `orders_raw` staging table. Invoice dates load as text because the source uses `M/D/YYYY H:MM`, which MySQL will not parse implicitly. |
| 2 | `sql/02_data_cleaning.sql` | Builds `orders_clean`: casts types, drops rows with no `CustomerID`, removes cancellations (invoice numbers starting with `C`) and non-positive quantity or price, parses dates with `STR_TO_DATE`, and computes `total_amount = quantity * unit_price`. Includes a reconciliation query showing exactly how many rows each rule removed. |
| 3 | `sql/03_cohort_retention.sql` | Assigns each customer a first-purchase month with `MIN(DATE_FORMAT(order_date, '%Y-%m-01'))`, joins it back to every order, and computes `cohort_index` with `TIMESTAMPDIFF`. Retention is `COUNT(DISTINCT customer_id)` per cohort and index, pivoted to Month 0 to Month 6 with conditional aggregation and saved as `vw_cohort_retention`. |
| 4 | `sql/04_rfm_segmentation.sql` | Snapshots the data at `MAX(order_date) + 1 day`, then scores each customer 1 to 5 with `NTILE(5)` window functions. Recency is ordered descending so a recent purchase scores 5. A `CASE WHEN` block assigns Champions, Loyal, Potential Loyalists, At-Risk, Hibernating and Needs Attention. Saved as `vw_rfm_segments`. |

Two MySQL-specific details are worth calling out because they break naive implementations:
- A view definition cannot contain a `WITH` clause, so the views in files 3 and 4 express their logic as derived tables. The readable CTE versions sit directly above each view for comparison.
- `NTILE(5)` splits customers into equal-sized buckets, not fixed score bands. That keeps tiers comparable as the customer base grows, at the cost of absolute thresholds.

## Excel reporting

`docs/excel_build_guide.md` documents the workbook build. The delivered workbook contains:
- A cohort retention matrix with a green colour-scale heatmap, cohorts down the rows and Month 0 to Month 6 across the columns.
- A pivot table of customers, total revenue and average customer value by RFM tier, with share of total for each measure.
- A bar chart of revenue by segment for the README screenshot.

## Screenshots

| Cohort retention heatmap | RFM revenue by segment |
| --- | --- |
| ![Cohort retention heatmap](docs/cohort_heatmap.png) | ![RFM segments](docs/rfm_segments.png) |

## Key findings

Findings below reflect the UCI Online Retail dataset. Re-run the queries on a fresh extract before quoting them, since cohort sizes vary with the reporting cut-off.

1. Month 1 retention is the single biggest drop in the curve. Most one-time buyers are decided in the first 30 days, so the highest-leverage campaign is a post-first-purchase sequence, not a long-term loyalty programme.
2. Retention stabilises after Month 2. Customers who place a second order keep returning at a materially flatter rate, which makes the second purchase the real conversion event to optimise.
3. Champions and Loyal customers generate the large majority of revenue from a minority of the customer base. Any discount aimed at these tiers dilutes margin on sales that would have happened anyway.
4. At-Risk customers carry meaningful historic value and a long recency gap. They are the highest-return win-back audience because the acquisition cost is already sunk.
5. Hibernating customers are numerous but contribute little revenue, so they belong in low-cost lifecycle email rather than paid retargeting.

## How to run

1. Install MySQL 8.0 and open MySQL Workbench.
2. Download the dataset and save it as `data/raw/online_retail.csv`.
3. Run the files in order: `01_create_tables.sql`, `02_data_cleaning.sql`, `03_cohort_retention.sql`, `04_rfm_segmentation.sql`. Update the `LOAD DATA LOCAL INFILE` path in file 1 first.
4. Verify with `SELECT * FROM vw_cohort_retention;` and `SELECT * FROM vw_rfm_segments LIMIT 100;`.
5. Build the workbook following `docs/excel_build_guide.md`.

## Repository structure

```
ecommerce-rfm-cohort-retention/
├── data/
│   └── raw/                  # source CSV (not committed)
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_data_cleaning.sql
│   ├── 03_cohort_retention.sql
│   └── 04_rfm_segmentation.sql
├── excel/                    # reporting workbook
├── docs/
│   ├── retention_playbook.md
│   ├── excel_build_guide.md
│   └── *.png                 # screenshots
└── README.md
```

## Tools

MySQL 8.0, SQL (CTEs, window functions, views), Microsoft Excel (Power Query, pivot tables, conditional formatting)

## Author

Nitya Patel, Data Analyst
