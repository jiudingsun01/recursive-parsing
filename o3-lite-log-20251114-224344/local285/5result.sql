WITH sales_data AS (
    SELECT
        substr(t."txn_date", 1, 4)                                    AS year,
        c."category_name",
        t."item_code",
        t."qty_sold(kg)"                                              AS qty_sold,
        t."unit_selling_px_rmb/kg"                                    AS sell_px,
        w."whsle_px_rmb-kg"                                           AS whsle_px,
        lr."loss_rate_%"                                              AS loss_rate
    FROM        veg_txn_df                          t
    INNER JOIN  veg_cat                             c  ON t."item_code" = c."item_code"
    LEFT  JOIN  veg_whsle_df                        w  ON w."item_code" = t."item_code"
                                                     AND w."whsle_date" = t."txn_date"
    LEFT  JOIN  veg_loss_rate_df                    lr ON lr."item_code" = t."item_code"
    WHERE t."sale/return" = 'sale'
      AND substr(t."txn_date", 1, 4) BETWEEN '2020' AND '2023'
)
SELECT
    year,
    "category_name",
    ROUND(AVG(whsle_px), 2)                                                   AS avg_wholesale_price,
    ROUND(MAX(whsle_px), 2)                                                   AS max_wholesale_price,
    ROUND(MIN(whsle_px), 2)                                                   AS min_wholesale_price,
    ROUND(MAX(whsle_px) - MIN(whsle_px), 2)                                   AS wholesale_price_diff,
    ROUND(SUM(whsle_px * qty_sold), 2)                                        AS total_wholesale_price,
    ROUND(SUM(sell_px  * qty_sold), 2)                                        AS total_selling_price,
    ROUND(AVG(loss_rate), 2)                                                  AS avg_loss_rate,
    ROUND(SUM((sell_px * qty_sold) * (loss_rate / 100.0)), 2)                 AS total_loss,
    ROUND(
        SUM(sell_px * qty_sold)
      - SUM(whsle_px * qty_sold)
      - SUM((sell_px * qty_sold) * (loss_rate / 100.0))
    , 2)                                                                      AS profit
FROM   sales_data
GROUP  BY year, "category_name"
ORDER  BY year, "category_name";