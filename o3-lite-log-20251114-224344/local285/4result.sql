WITH sales_data AS (
    /*--------------------------------------------------------------------
      Bring together every sale with its wholesale price, loss rate
      and category, keeping only the years 2020-2023 and “sale” records
    --------------------------------------------------------------------*/
    SELECT
        vc."category_name"                     AS category,
        strftime('%Y', vt."txn_date")          AS sales_year,
        vt."item_code",
        vt."qty_sold(kg)"                      AS qty_sold,
        vt."unit_selling_px_rmb/kg"            AS sell_px,
        /* total selling revenue for this line */
        vt."qty_sold(kg)" * vt."unit_selling_px_rmb/kg"             AS sell_amt,
        /* current wholesale price (0 if none found) */
        COALESCE(vw."whsle_px_rmb-kg", 0)      AS whsle_px,
        /* total wholesale cost for this line */
        vt."qty_sold(kg)" * COALESCE(vw."whsle_px_rmb-kg",0)        AS whsle_amt,
        /* loss-rate percentage for the item (0 if missing) */
        COALESCE(vl."loss_rate_%", 0)          AS loss_pct
    FROM veg_txn_df vt
    LEFT JOIN veg_whsle_df vw
           ON vt."item_code" = vw."item_code"
          AND substr(vt."txn_date",1,10) = substr(vw."whsle_date",1,10)
    LEFT JOIN veg_cat vc
           ON vt."item_code" = vc."item_code"
    LEFT JOIN veg_loss_rate_df vl
           ON vt."item_code" = vl."item_code"
    WHERE vt."sale/return" = 'sale'
      AND CAST(strftime('%Y', vt."txn_date") AS INTEGER) BETWEEN 2020 AND 2023
),
/*--------------------------------------------------------------------
  Work out the line-level loss amount
--------------------------------------------------------------------*/
line_calcs AS (
    SELECT
        category,
        sales_year,
        whsle_px,
        sell_amt,
        whsle_amt,
        loss_pct,
        /* monetary loss for the line */
        sell_amt * loss_pct / 100.0            AS loss_amt
    FROM sales_data
),
/*--------------------------------------------------------------------
  Aggregate to year & category, then calculate required metrics
--------------------------------------------------------------------*/
year_cat_summary AS (
    SELECT
        sales_year                              AS year,
        category,
        ROUND(AVG(whsle_px), 2)                 AS avg_wholesale_price,
        ROUND(MAX(whsle_px), 2)                 AS max_wholesale_price,
        ROUND(MIN(whsle_px), 2)                 AS min_wholesale_price,
        ROUND(MAX(whsle_px) - MIN(whsle_px), 2) AS wholesale_price_difference,
        ROUND(SUM(whsle_amt), 2)                AS total_wholesale_price,
        ROUND(SUM(sell_amt), 2)                 AS total_selling_price,
        ROUND(AVG(loss_pct), 2)                 AS avg_loss_rate,
        ROUND(SUM(loss_amt), 2)                 AS total_loss,
        ROUND(SUM(sell_amt) - SUM(whsle_amt) - SUM(loss_amt), 2) AS profit
    FROM line_calcs
    GROUP BY sales_year, category
)
/*--------------------------------------------------------------------
  Final output
--------------------------------------------------------------------*/
SELECT
    year,
    category,
    avg_wholesale_price,
    max_wholesale_price,
    min_wholesale_price,
    wholesale_price_difference,
    total_wholesale_price,
    total_selling_price,
    avg_loss_rate,
    total_loss,
    profit
FROM year_cat_summary
ORDER BY year, category;