WITH sales_data AS (
    SELECT
        CAST(strftime('%Y', t."txn_date") AS INTEGER)               AS year,
        c."category_name"                                           AS category,
        w."whsle_px_rmb-kg"                                         AS whsle_px_kg,
        t."unit_selling_px_rmb/kg"                                  AS sell_px_kg,
        t."qty_sold(kg)"                                            AS qty_kg,
        (t."qty_sold(kg)" * w."whsle_px_rmb-kg")                    AS wholesale_total,
        (t."qty_sold(kg)" * t."unit_selling_px_rmb/kg")             AS selling_total,
        l."loss_rate_%"                                             AS loss_rate_pct
    FROM veg_txn_df                       AS t
    JOIN veg_whsle_df                     AS w
         ON  t."item_code" = w."item_code"
         AND t."txn_date"  = w."whsle_date"
    JOIN veg_cat                          AS c
         ON t."item_code" = c."item_code"
    LEFT JOIN veg_loss_rate_df            AS l
         ON t."item_code" = l."item_code"
    WHERE t."sale/return" = 'sale'
      AND CAST(strftime('%Y', t."txn_date") AS INTEGER) BETWEEN 2020 AND 2023
)
SELECT
    year,
    category                                                    AS category_name,
    ROUND(AVG(wshle.whsle_px_kg), 2)                            AS avg_wholesale_price,
    ROUND(MAX(wshle.whsle_px_kg), 2)                            AS max_wholesale_price,
    ROUND(MIN(wshle.whsle_px_kg), 2)                            AS min_wholesale_price,
    ROUND(MAX(wshle.whsle_px_kg) - MIN(wshle.whsle_px_kg), 2)   AS wholesale_price_difference,
    ROUND(SUM(wshle.wholesale_total), 2)                        AS total_wholesale_price,
    ROUND(SUM(wshle.selling_total), 2)                          AS total_selling_price,
    ROUND(AVG(wshle.loss_rate_pct), 2)                          AS avg_loss_rate,
    ROUND(SUM(wshle.selling_total * COALESCE(wshle.loss_rate_pct, 0) / 100), 2)
                                                               AS total_loss,
    ROUND(
        SUM(wshle.selling_total) 
        - SUM(wshle.wholesale_total) 
        - SUM(wshle.selling_total * COALESCE(wshle.loss_rate_pct, 0) / 100),
        2
    )                                                           AS profit
FROM sales_data AS wshle
GROUP BY year, category
ORDER BY year, category;