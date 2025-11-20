WITH txn AS (
    SELECT
        CAST(strftime('%Y', substr(vtd."txn_date", 1, 10)) AS INTEGER)      AS year,
        vtd."item_code",
        vtd."qty_sold(kg)"                                                 AS qty_sold,
        vtd."unit_selling_px_rmb/kg"                                       AS sell_px,
        vwd."whsle_px_rmb-kg"                                              AS whsle_px,
        vld."loss_rate_%"                                                  AS loss_rate,
        vc."category_name"
    FROM "veg_txn_df"                     AS vtd
    JOIN "veg_whsle_df"                   AS vwd
         ON vtd."item_code" = vwd."item_code"
        AND date(vtd."txn_date") = date(vwd."whsle_date")
    JOIN "veg_cat"                        AS vc
         ON vtd."item_code" = vc."item_code"
    LEFT JOIN "veg_loss_rate_df"          AS vld
         ON vtd."item_code" = vld."item_code"
    WHERE CAST(strftime('%Y', substr(vtd."txn_date", 1, 10)) AS INTEGER)
          BETWEEN 2020 AND 2023
),
agg AS (
    SELECT
        year,
        "category_name",
        AVG(whsle_px)                                        AS avg_wholesale_price,
        MAX(whsle_px)                                        AS max_wholesale_price,
        MIN(whsle_px)                                        AS min_wholesale_price,
        SUM(whsle_px * qty_sold)                             AS total_wholesale_price,
        SUM(sell_px  * qty_sold)                             AS total_selling_price,
        AVG(loss_rate)                                       AS avg_loss_rate,
        SUM( (sell_px * qty_sold) * (loss_rate / 100.0) )    AS total_loss
    FROM txn
    GROUP BY year, "category_name"
)
SELECT
    year,
    "category_name",
    ROUND(avg_wholesale_price, 2)                    AS avg_wholesale_price,
    ROUND(max_wholesale_price, 2)                    AS max_wholesale_price,
    ROUND(min_wholesale_price, 2)                    AS min_wholesale_price,
    ROUND(max_wholesale_price - min_wholesale_price, 2)
                                                    AS wholesale_price_difference,
    ROUND(total_wholesale_price, 2)                  AS total_wholesale_price,
    ROUND(total_selling_price, 2)                    AS total_selling_price,
    ROUND(avg_loss_rate, 2)                          AS avg_loss_rate,
    ROUND(total_loss, 2)                             AS total_loss,
    ROUND(total_selling_price
          - total_wholesale_price
          - total_loss, 2)                           AS profit
FROM agg
ORDER BY year, "category_name";