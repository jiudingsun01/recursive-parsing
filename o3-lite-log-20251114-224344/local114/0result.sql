WITH orders_join AS (
    /* 1.  Bring together each order with its account, sales-rep and region */
    SELECT
        o.id                     AS order_id,
        r.id                     AS region_id,
        r.name                   AS region_name,
        sr.id                    AS sales_rep_id,
        sr.name                  AS sales_rep_name,
        o.total_amt_usd          AS order_amount
    FROM            web_orders      AS o
    JOIN            web_accounts    AS a   ON o.account_id   = a.id
    JOIN            web_sales_reps  AS sr  ON a.sales_rep_id = sr.id
    JOIN            web_region      AS r   ON sr.region_id   = r.id
),

/* 2.  Region-level totals (orders and sales) */
region_totals AS (
    SELECT
        region_id,
        region_name,
        COUNT(order_id)                AS total_orders,
        ROUND(SUM(order_amount), 4)    AS region_total_sales
    FROM orders_join
    GROUP BY region_id, region_name
),

/* 3.  Sales-rep totals inside each region */
rep_totals AS (
    SELECT
        region_id,
        sales_rep_id,
        sales_rep_name,
        ROUND(SUM(order_amount), 4)    AS rep_total_sales
    FROM orders_join
    GROUP BY region_id, sales_rep_id, sales_rep_name
),

/* 4.  Highest sales amount achieved by any rep in each region */
max_sales_per_region AS (
    SELECT
        region_id,
        MAX(rep_total_sales) AS max_rep_sales
    FROM rep_totals
    GROUP BY region_id
),

/* 5.  Keep every rep whose sales equal that regional maximum (handles ties) */
top_reps AS (
    SELECT
        rt.region_id,
        rt.sales_rep_name,
        rt.rep_total_sales
    FROM rep_totals rt
    JOIN max_sales_per_region ms
         ON rt.region_id      = ms.region_id
        AND rt.rep_total_sales = ms.max_rep_sales
)

/* 6.  Final report */
SELECT
    rg.region_name                                   AS region,
    rg.total_orders,
    rg.region_total_sales                            AS total_sales_amount_usd,
    tr.sales_rep_name                                AS top_sales_rep_name,
    tr.rep_total_sales                               AS top_sales_rep_sales_amount_usd
FROM       region_totals rg
JOIN       top_reps      tr  ON rg.region_id = tr.region_id
ORDER BY   rg.region_name,
           tr.sales_rep_name;