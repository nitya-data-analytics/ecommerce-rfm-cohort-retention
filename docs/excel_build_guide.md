# Excel Build Guide

Steps to reproduce the reporting workbook from the MySQL views.

## 1. Connect
1. Open a blank workbook, then Data > Get Data > From Database > From MySQL Database.
2. Server: `localhost`, database: `ecommerce_analytics`.
3. Select `vw_cohort_retention` and `vw_rfm_segments`, then Load To > PivotTable / Table on separate sheets.

If the MySQL connector is unavailable, export each view with `SELECT * FROM vw_cohort_retention;` in Workbench, then Data > From Text/CSV.

## 2. Cohort retention heatmap
1. Sheet `Cohort`: paste `vw_cohort_retention` as values.
2. Keep `cohort_month` and `cohort_customers` in columns A and B, with `month_0` to `month_6` in C to I.
3. Select C2:I<last row>, then Home > Conditional Formatting > Color Scale > Green-White (or a 3-color scale from red at 0 to green at 60).
4. Freeze the header row and column A, then format all rate cells as `0.0"%"` with no decimals on the axis labels.
5. Add a note under the table: retention is measured on customers, not revenue.

## 3. RFM summary pivot
1. Sheet `RFM`: insert a PivotTable from the `vw_rfm_segments` table on a new sheet named `RFM Summary`.
2. Rows: `segment`. Values: Count of `customer_id` (rename to Customers), Sum of `monetary` (Total Revenue), Average of `monetary` (Average Customer Value).
3. Sort by Total Revenue descending, then add % of Grand Total for both Customers and Revenue using Show Values As.
4. Insert a clustered bar chart of Total Revenue by segment and place it beside the pivot.

## 4. Delivery checks
- Every figure on the workbook should reconcile to the SQL summary query at the bottom of `04_rfm_segmentation.sql`.
- Screenshot the heatmap and the bar chart into `/docs/` for the README.
- Name the file `excel/ecommerce_rfm_cohort_analysis.xlsx` so the README link resolves.
