WITH orders AS (
    /* enrich every web order with its sales-rep and region */
    SELECT  wo.id                         AS order_id,
            wo.total_amt_usd              AS order_amt,
            wa.sales_rep_id               AS sales_rep_id,
            ws.name                       AS sales_rep_name,
            wr.id                         AS region_id,
            wr.name                       AS region_name
    FROM        web_orders   wo
    JOIN        web_accounts wa  ON wo.account_id = wa.id
    JOIN        web_sales_reps ws ON wa.sales_rep_id = ws.id
    JOIN        web_region    wr  ON ws.region_id   = wr.id
),
/* region–level overall figures */
region_stats AS (
    SELECT  region_id,
            region_name,
            COUNT(order_id)              AS num_orders,
            SUM(order_amt)               AS region_total_sales
    FROM    orders
    GROUP BY region_id, region_name
),
/* sales-rep totals inside each region */
rep_stats AS (
    SELECT  region_id,
            region_name,
            sales_rep_id,
            sales_rep_name,
            SUM(order_amt)               AS rep_total_sales
    FROM    orders
    GROUP BY region_id, region_name, sales_rep_id, sales_rep_name
),
/* find the maximum sales amount achieved by any rep in each region */
rep_with_max_flag AS (
    SELECT  r.*,
            ( SELECT MAX(rep_total_sales)
              FROM   rep_stats
              WHERE  region_id = r.region_id ) AS max_region_sales
    FROM    rep_stats r
),
/* keep only the reps whose sales equal the regional maximum (handle ties) */
top_reps AS (
    SELECT  region_id,
            sales_rep_name,
            rep_total_sales
    FROM    rep_with_max_flag
    WHERE   rep_total_sales = max_region_sales
)
SELECT  rs.region_name                     AS region,
        rs.num_orders,
        ROUND(rs.region_total_sales,4)     AS region_total_sales,
        tr.sales_rep_name                  AS top_sales_rep,
        ROUND(tr.rep_total_sales,4)        AS top_rep_sales
FROM        region_stats rs
JOIN        top_reps     tr ON rs.region_id = tr.region_id
ORDER BY    region,
            top_sales_rep;