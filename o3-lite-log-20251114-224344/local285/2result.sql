WITH txn AS (
    SELECT
        substr("txn_date", 1, 4)          AS year,
        "item_code",
        SUM("qty_sold(kg)")              AS qty_kg,
        SUM("qty_sold(kg)" * "unit_selling_px_rmb/kg"
            * (1 - "discount(%)" / 100.0)) AS selling_value
    FROM veg_txn_df
    WHERE substr("txn_date", 1, 4) BETWEEN '2020' AND '2023'
      AND "sale/return" = 'sale'
    GROUP BY year, "item_code"
),
wh AS (
    SELECT
        substr("whsle_date", 1, 4)        AS year,
        "item_code",
        AVG("whsle_px_rmb-kg")            AS avg_wh_px,
        MAX("whsle_px_rmb-kg")            AS max_wh_px,
        MIN("whsle_px_rmb-kg")            AS min_wh_px
    FROM veg_whsle_df
    WHERE substr("whsle_date", 1, 4) BETWEEN '2020' AND '2023'
    GROUP BY year, "item_code"
),
base AS (
    SELECT
        t.year,
        COALESCE(vc.category_name,'Unknown')      AS category_name,
        t.item_code,
        t.qty_kg,
        t.selling_value,
        wh.avg_wh_px,
        wh.max_wh_px,
        wh.min_wh_px,
        t.qty_kg * wh.avg_wh_px                  AS wh_value,
        COALESCE(vl."loss_rate_%",0)             AS loss_rate,
        t.selling_value * COALESCE(vl."loss_rate_%",0)/100.0 AS loss_value
    FROM txn t
    JOIN wh              ON t.year = wh.year AND t.item_code = wh.item_code
    LEFT JOIN veg_cat vc ON t.item_code = vc.item_code
    LEFT JOIN veg_loss_rate_df vl ON t.item_code = vl.item_code
)
SELECT
    year                                   AS calendar_year,
    category_name,
    ROUND(AVG(avg_wh_px),2)                AS avg_wholesale_price,
    ROUND(MAX(max_wh_px),2)                AS max_wholesale_price,
    ROUND(MIN(min_wh_px),2)                AS min_wholesale_price,
    ROUND(MAX(max_wh_px) - MIN(min_wh_px),2) AS wholesale_price_difference,
    ROUND(SUM(wh_value),2)                 AS total_wholesale_price,
    ROUND(SUM(selling_value),2)            AS total_selling_price,
    ROUND(AVG(loss_rate),2)                AS avg_loss_rate,
    ROUND(SUM(loss_value),2)               AS total_loss,
    ROUND(SUM(selling_value) - SUM(wh_value) - SUM(loss_value),2) AS profit
FROM base
GROUP BY year, category_name
ORDER BY calendar_year, category_name;