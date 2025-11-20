/*--------------------------------------------------------------------
Web Sales Report by Region
For every region:
  • total number of web orders
  • total sales amount (USD)
  • every sales-representative(s) whose own sales amount equals the
    highest rep-total in that region (ties included)
--------------------------------------------------------------------*/
WITH order_data AS (          -- enrich every web order with rep/region
    SELECT
        wr.id                    AS region_id,
        wr.name                  AS region_name,
        ws.id                    AS sales_rep_id,
        ws.name                  AS sales_rep_name,
        wo.id                    AS order_id,
        wo.total_amt_usd
    FROM   web_orders      wo
    JOIN   web_accounts    wa  ON wo.account_id = wa.id
    JOIN   web_sales_reps  ws  ON wa.sales_rep_id = ws.id
    JOIN   web_region      wr  ON ws.region_id   = wr.id
),
region_totals AS (             -- overall region-level metrics
    SELECT
        region_id,
        region_name,
        COUNT(order_id)                              AS number_of_orders,
        ROUND(SUM(total_amt_usd), 4)                 AS total_sales_amount
    FROM   order_data
    GROUP  BY region_id, region_name
),
rep_totals AS (                -- sales per rep inside each region
    SELECT
        region_id,
        region_name,
        sales_rep_id,
        sales_rep_name,
        ROUND(SUM(total_amt_usd), 4) AS rep_sales_amount
    FROM   order_data
    GROUP  BY region_id, region_name, sales_rep_id, sales_rep_name
),
rep_ranks AS (                 -- determine max rep sales in each region
    SELECT
        rt.*,
        MAX(rt.rep_sales_amount) OVER (PARTITION BY rt.region_id)
        AS max_sales_in_region
    FROM   rep_totals rt
),
top_reps AS (                  -- keep only the top rep(s) per region
    SELECT
        region_id,
        region_name,
        sales_rep_name,
        rep_sales_amount
    FROM   rep_ranks
    WHERE  rep_sales_amount = max_sales_in_region
)
SELECT
    rt.region_name,
    rt.number_of_orders,
    rt.total_sales_amount,
    tr.sales_rep_name         AS top_sales_rep_name,
    tr.rep_sales_amount       AS top_sales_rep_sales_amount
FROM   top_reps      tr
JOIN   region_totals rt
       ON rt.region_id = tr.region_id
ORDER  BY rt.region_name,
          tr.sales_rep_name;