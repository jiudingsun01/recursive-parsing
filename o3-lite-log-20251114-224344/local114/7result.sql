WITH orders_join AS (
    SELECT
        wr."name"          AS region_name,
        wsr."id"           AS sales_rep_id,
        wsr."name"         AS sales_rep_name,
        wo."id"            AS order_id,
        wo."total_amt_usd" AS total_amt_usd
    FROM "web_orders"      wo
    JOIN "web_accounts"    wa  ON wo."account_id" = wa."id"
    JOIN "web_sales_reps"  wsr ON wa."sales_rep_id" = wsr."id"
    JOIN "web_region"      wr  ON wsr."region_id" = wr."id"
),

rep_sales_region AS (
    /* total sales per sales rep within each region */
    SELECT
        region_name,
        sales_rep_id,
        sales_rep_name,
        SUM(total_amt_usd) AS sales_rep_amount
    FROM orders_join
    GROUP BY region_name, sales_rep_id, sales_rep_name
),

region_stats AS (
    /* overall region-level order count and sales */
    SELECT
        region_name,
        COUNT(order_id)        AS number_of_orders,
        SUM(total_amt_usd)     AS total_sales_amount
    FROM orders_join
    GROUP BY region_name
),

max_rep_sales AS (
    /* highest rep sales amount in each region */
    SELECT
        region_name,
        MAX(sales_rep_amount) AS max_sales_amount
    FROM rep_sales_region
    GROUP BY region_name
),

top_reps AS (
    /* reps who achieved the regional maximum (handles ties) */
    SELECT
        r.region_name,
        r.sales_rep_name,
        r.sales_rep_amount
    FROM rep_sales_region r
    JOIN max_rep_sales m
      ON r.region_name      = m.region_name
     AND r.sales_rep_amount = m.max_sales_amount
)

SELECT
    rs.region_name,
    rs.number_of_orders,
    ROUND(rs.total_sales_amount, 4) AS total_sales_amount,
    tr.sales_rep_name               AS top_sales_rep_name,
    ROUND(tr.sales_rep_amount, 4)   AS top_sales_rep_amount
FROM region_stats rs
JOIN top_reps tr
  ON rs.region_name = tr.region_name
ORDER BY rs.region_name,
         tr.sales_rep_name;