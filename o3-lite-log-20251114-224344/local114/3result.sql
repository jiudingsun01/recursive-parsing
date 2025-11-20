WITH order_data AS (
    /* 1. Attach every web order to its sales rep and region */
    SELECT
        o.id                       AS order_id,
        o.total_amt_usd            AS order_amount,
        r.id                       AS region_id,
        r.name                     AS region_name,
        s.id                       AS sales_rep_id,
        s.name                     AS sales_rep_name
    FROM   web_orders      AS o
    JOIN   web_accounts    AS a  ON o.account_id   = a.id
    JOIN   web_sales_reps  AS s  ON a.sales_rep_id = s.id
    JOIN   web_region      AS r  ON s.region_id    = r.id
),

/* 2. Total sales per sales-rep within each region */
rep_region_sales AS (
    SELECT
        region_id,
        region_name,
        sales_rep_id,
        sales_rep_name,
        SUM(order_amount)          AS rep_total_sales
    FROM   order_data
    GROUP  BY region_id, sales_rep_id
),

/* 3. Region-level order count and total sales */
region_summary AS (
    SELECT
        region_id,
        region_name,
        COUNT(order_id)            AS num_orders,
        SUM(order_amount)          AS total_sales
    FROM   order_data
    GROUP  BY region_id
),

/* 4. Highest rep sales figure in every region */
max_rep_sales AS (
    SELECT
        region_id,
        MAX(rep_total_sales)       AS max_rep_sales
    FROM   rep_region_sales
    GROUP  BY region_id
),

/* 5. Pick all reps whose sales equal the regional maximum (handles ties) */
top_reps AS (
    SELECT
        rrs.region_id,
        rrs.sales_rep_name,
        rrs.rep_total_sales
    FROM   rep_region_sales AS rrs
    JOIN   max_rep_sales    AS mrs
           ON  rrs.region_id      = mrs.region_id
           AND rrs.rep_total_sales = mrs.max_rep_sales
)

/* 6. Final report */
SELECT
    rs.region_name                               AS region,
    rs.num_orders                                AS number_of_orders,
    ROUND(rs.total_sales, 4)                     AS total_sales_amount,
    tr.sales_rep_name                            AS top_sales_rep,
    ROUND(tr.rep_total_sales, 4)                 AS top_rep_sales_amount
FROM   region_summary AS rs
JOIN   top_reps       AS tr  ON rs.region_id = tr.region_id
ORDER  BY rs.region_name,
          tr.sales_rep_name;