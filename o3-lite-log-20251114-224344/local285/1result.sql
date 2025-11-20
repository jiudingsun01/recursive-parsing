WITH
--------------------------------------------------------------------
-- 1.  Transactions with item-level and category information
--------------------------------------------------------------------
vt AS (
    SELECT
        v."item_code",
        strftime('%Y', v."txn_date")                AS year,
        c."category_name"                           AS category,
        CAST(v."qty_sold(kg)"            AS REAL)   AS qty,
        CAST(v."unit_selling_px_rmb/kg"  AS REAL)   AS sell_px
    FROM veg_txn_df        v
    JOIN veg_cat           c  ON v."item_code" = c."item_code"
    WHERE strftime('%Y', v."txn_date") BETWEEN '2020' AND '2023'
),
--------------------------------------------------------------------
-- 2.  Wholesale price data with category and year
--------------------------------------------------------------------
vw AS (
    SELECT
        w."item_code",
        strftime('%Y', w."whsle_date")              AS year,
        c."category_name"                           AS category,
        CAST(w."whsle_px_rmb-kg"        AS REAL)    AS whsle_px
    FROM veg_whsle_df      w
    JOIN veg_cat           c  ON w."item_code" = c."item_code"
    WHERE strftime('%Y', w."whsle_date") BETWEEN '2020' AND '2023'
),
--------------------------------------------------------------------
-- 3.  Loss-rate reference table
--------------------------------------------------------------------
loss_ref AS (
    SELECT
        l."item_code",
        CAST(l."loss_rate_%"          AS REAL)      AS loss_rate
    FROM veg_loss_rate_df  l
),
--------------------------------------------------------------------
-- 4.  Year- & category-level stats for wholesale prices
--------------------------------------------------------------------
wholesale_stats AS (
    SELECT
        year,
        category,
        AVG(whsle_px) AS avg_wholesale_price,
        MAX(whsle_px) AS max_wholesale_price,
        MIN(whsle_px) AS min_wholesale_price
    FROM vw
    GROUP BY year, category
),
--------------------------------------------------------------------
-- 5.  Year- & category-level selling totals
--------------------------------------------------------------------
selling_totals AS (
    SELECT
        year,
        category,
        SUM(qty * sell_px)      AS total_selling_price,
        SUM(qty)                AS total_qty
    FROM vt
    GROUP BY year, category
),
--------------------------------------------------------------------
-- 6.  Year- & category-level wholesale cost
--     (quantity sold * avg wholesale price for that item & year)
--------------------------------------------------------------------
wholesale_costs AS (
    SELECT
        vt.year,
        vt.category,
        SUM(vt.qty * iw.avg_item_wholesale) AS total_wholesale_price
    FROM vt
    JOIN (
        SELECT
            item_code,
            year,
            AVG(whsle_px) AS avg_item_wholesale
        FROM vw
        GROUP BY item_code, year
    ) AS iw
      ON vt.item_code = iw.item_code
     AND vt.year      = iw.year
    GROUP BY vt.year, vt.category
),
--------------------------------------------------------------------
-- 7.  Year- & category-level loss statistics
--------------------------------------------------------------------
loss_totals AS (
    SELECT
        vt.year,
        vt.category,
        AVG(COALESCE(lr.loss_rate,0))                              AS avg_loss_rate,
        SUM(vt.qty * vt.sell_px * COALESCE(lr.loss_rate,0)/100.0)  AS total_loss
    FROM vt
    LEFT JOIN loss_ref lr
      ON vt.item_code = lr.item_code
    GROUP BY vt.year, vt.category
)
--------------------------------------------------------------------
-- 8.  Final report
--------------------------------------------------------------------
SELECT
    ws.year,
    ws.category,
    ROUND(ws.avg_wholesale_price,2)                           AS avg_wholesale_price,
    ROUND(ws.max_wholesale_price,2)                           AS max_wholesale_price,
    ROUND(ws.min_wholesale_price,2)                           AS min_wholesale_price,
    ROUND(ws.max_wholesale_price - ws.min_wholesale_price,2)  AS wholesale_price_difference,
    ROUND(wc.total_wholesale_price,2)                         AS total_wholesale_price,
    ROUND(st.total_selling_price,2)                           AS total_selling_price,
    ROUND(lt.avg_loss_rate,2)                                 AS avg_loss_rate,
    ROUND(lt.total_loss,2)                                    AS total_loss,
    ROUND(st.total_selling_price - wc.total_wholesale_price - lt.total_loss,2)
                                                             AS profit
FROM wholesale_stats   ws
JOIN wholesale_costs   wc  ON ws.year = wc.year AND ws.category = wc.category
JOIN selling_totals    st  ON ws.year = st.year AND ws.category = st.category
JOIN loss_totals       lt  ON ws.year = lt.year AND ws.category = lt.category
ORDER BY
    ws.year,
    ws.category;