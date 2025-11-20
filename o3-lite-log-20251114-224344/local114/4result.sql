WITH region_totals AS (
    /* 1. overall orders count and total sales for each region */
    SELECT
        r.id                    AS region_id,
        r.name                  AS region_name,
        COUNT(o.id)             AS orders_cnt,
        SUM(o.total_amt_usd)    AS region_sales_amt
    FROM web_orders        AS o
    JOIN web_accounts      AS a   ON o.account_id   = a.id
    JOIN web_sales_reps    AS sr  ON a.sales_rep_id = sr.id
    JOIN web_region        AS r   ON sr.region_id   = r.id
    GROUP BY r.id, r.name
),
rep_sales AS (
    /* 2. total sales amount for every sales rep within each region,
          together with the max-sales figure of that region            */
    SELECT
        r.id                             AS region_id,
        r.name                           AS region_name,
        sr.id                            AS rep_id,
        sr.name                          AS rep_name,
        SUM(o.total_amt_usd)             AS rep_sales_amt,
        MAX( SUM(o.total_amt_usd) )
          OVER (PARTITION BY r.id)       AS region_max_sales
    FROM web_orders        AS o
    JOIN web_accounts      AS a   ON o.account_id   = a.id
    JOIN web_sales_reps    AS sr  ON a.sales_rep_id = sr.id
    JOIN web_region        AS r   ON sr.region_id   = r.id
    GROUP BY r.id, r.name, sr.id, sr.name
)
SELECT
    rt.region_name                          AS region,
    rt.orders_cnt                           AS number_of_orders,
    ROUND(rt.region_sales_amt, 4)           AS total_region_sales_usd,
    rs.rep_name                             AS top_sales_rep_name,
    ROUND(rs.rep_sales_amt, 4)              AS top_sales_rep_sales_usd
FROM rep_sales  AS rs
JOIN region_totals AS rt
     ON rs.region_id = rt.region_id
/* keep only the rep(s) whose sales equal the regional maximum */
WHERE rs.rep_sales_amt = rs.region_max_sales
ORDER BY rt.region_name, rs.rep_name;