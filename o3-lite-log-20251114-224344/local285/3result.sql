WITH combined AS (
    SELECT
        substr(t."txn_date", 1, 4)                    AS year,
        c."category_name"                            AS category_name,
        w."whsle_px_rmb-kg"                          AS wholesale_price,
        t."unit_selling_px_rmb/kg"                   AS selling_price,
        t."qty_sold(kg)"                             AS qty,
        COALESCE(l."loss_rate_%", 0)                 AS loss_rate
    FROM veg_txn_df                       AS t
    JOIN veg_whsle_df                     AS w
         ON t."item_code"  = w."item_code"
        AND t."txn_date"   = w."whsle_date"
    JOIN veg_cat                          AS c
         ON t."item_code"  = c."item_code"
    LEFT JOIN veg_loss_rate_df            AS l
         ON t."item_code"  = l."item_code"
    WHERE substr(t."txn_date", 1, 4) BETWEEN '2020' AND '2023'
),
aggregated AS (
    SELECT
        year,
        category_name,
        AVG(wholesale_price)                                         AS avg_wholesale_price,
        MAX(wholesale_price)                                         AS max_wholesale_price,
        MIN(wholesale_price)                                         AS min_wholesale_price,
        MAX(wholesale_price) - MIN(wholesale_price)                  AS wholesale_price_difference,
        SUM(qty * wholesale_price)                                   AS total_wholesale_price,
        SUM(qty * selling_price)                                     AS total_selling_price,
        AVG(loss_rate)                                               AS average_loss_rate,
        SUM(qty * selling_price * loss_rate / 100.0)                 AS total_loss
    FROM combined
    GROUP BY year, category_name
)
SELECT
    year,
    category_name,
    ROUND(avg_wholesale_price,        2)  AS avg_wholesale_price,
    ROUND(max_wholesale_price,        2)  AS max_wholesale_price,
    ROUND(min_wholesale_price,        2)  AS min_wholesale_price,
    ROUND(wholesale_price_difference, 2)  AS wholesale_price_difference,
    ROUND(total_wholesale_price,      2)  AS total_wholesale_price,
    ROUND(total_selling_price,        2)  AS total_selling_price,
    ROUND(average_loss_rate,          2)  AS average_loss_rate,
    ROUND(total_loss,                 2)  AS total_loss,
    ROUND(total_selling_price - total_wholesale_price - total_loss, 2) AS profit
FROM aggregated
ORDER BY year, category_name;