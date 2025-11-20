WITH orders_with_region AS (
    /* 1. Attach every web order to its sales rep and region */
    SELECT
        wo.id                           AS order_id,
        wr.name                         AS region_name,
        wsr.id                          AS rep_id,
        wsr.name                        AS rep_name,
        wo.total_amt_usd                AS order_amount
    FROM   web_orders      AS wo
    JOIN   web_accounts    AS wa   ON wo.account_id = wa.id
    JOIN   web_sales_reps  AS wsr  ON wa.sales_rep_id = wsr.id
    JOIN   web_region      AS wr   ON wsr.region_id   = wr.id
),
region_stats AS (
    /* 2. Overall region-level metrics */
    SELECT
        region_name,
        COUNT(order_id)                       AS number_of_orders,
        ROUND(SUM(order_amount),4)            AS total_sales_amount
    FROM   orders_with_region
    GROUP  BY region_name
),
rep_sales AS (
    /* 3. Sales per rep within each region */
    SELECT
        region_name,
        rep_id,
        rep_name,
        ROUND(SUM(order_amount),4)            AS rep_sales_amount
    FROM   orders_with_region
    GROUP  BY region_name, rep_id, rep_name
),
region_max AS (
    /* 4. Highest rep sales amount per region */
    SELECT
        region_name,
        MAX(rep_sales_amount)                 AS max_sales_amount
    FROM   rep_sales
    GROUP  BY region_name
),
top_reps AS (
    /* 5. Keep only the reps whose sales equal the regional maximum (handles ties) */
    SELECT
        rs.region_name,
        rs.number_of_orders,
        rs.total_sales_amount,
        rp.rep_name,
        rp.rep_sales_amount
    FROM   region_stats rs
    JOIN   rep_sales   rp ON rs.region_name = rp.region_name
    JOIN   region_max  rm ON rp.region_name = rm.region_name
                         AND rp.rep_sales_amount = rm.max_sales_amount
)
SELECT
    region_name,
    number_of_orders,
    total_sales_amount,
    rep_name      AS top_sales_rep_name,
    rep_sales_amount AS top_sales_amount
FROM   top_reps
ORDER  BY region_name,
          top_sales_rep_name;