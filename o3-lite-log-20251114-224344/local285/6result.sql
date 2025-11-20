/*  Financial performance of vegetable wholesale business (2020-2023)
    – Year × Category level metrics                                    */

WITH txns AS (
    /* Join sales, wholesale price, category and loss-rate tables */
    SELECT
        CAST(strftime('%Y', vt."txn_date") AS INTEGER)         AS year,
        vc."category_name"                                     AS category,
        vw."whsle_px_rmb-kg"                                   AS whsle_px,
        vt."qty_sold(kg)" * vw."whsle_px_rmb-kg"               AS whsle_cost,
        vt."qty_sold(kg)" *
        vt."unit_selling_px_rmb/kg" *
        (1 - COALESCE(vt."discount(%)",0)/100.0)               AS sell_revenue,
        COALESCE(vlr."loss_rate_%",0)                          AS loss_rate,
        vt."qty_sold(kg)" * vw."whsle_px_rmb-kg"
        * COALESCE(vlr."loss_rate_%",0)/100.0                  AS loss_cost
    FROM   veg_txn_df                    vt
    JOIN   veg_whsle_df                  vw
           ON vt."item_code" = vw."item_code"
          AND vt."txn_date" = vw."whsle_date"
    JOIN   veg_cat                       vc
           ON vt."item_code" = vc."item_code"
    LEFT JOIN veg_loss_rate_df           vlr
           ON vt."item_code" = vlr."item_code"
    WHERE  CAST(strftime('%Y', vt."txn_date") AS INTEGER) BETWEEN 2020 AND 2023
)
SELECT
    year,
    category,
    ROUND(AVG(whsle_px),2)                                   AS avg_wholesale_price,
    ROUND(MAX(whsle_px),2)                                   AS max_wholesale_price,
    ROUND(MIN(whsle_px),2)                                   AS min_wholesale_price,
    ROUND(MAX(whsle_px) - MIN(whsle_px),2)                   AS wholesale_price_difference,
    ROUND(SUM(whsle_cost),2)                                 AS total_wholesale_price,
    ROUND(SUM(sell_revenue),2)                               AS total_selling_price,
    ROUND(AVG(loss_rate),2)                                  AS avg_loss_rate,
    ROUND(SUM(loss_cost),2)                                  AS total_loss,
    ROUND(SUM(sell_revenue) - SUM(whsle_cost) - SUM(loss_cost),2) AS profit
FROM   txns
GROUP  BY year, category
ORDER  BY year, category;