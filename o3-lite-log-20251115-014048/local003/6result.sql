/* -----------------------------------------------------------
   RFM SEGMENTATION & AVERAGE-SALE PER ORDER – delivered orders
   ------------------------------------------------------------
   –  Recency  : number of days between a customer’s most recent
                 purchase date and the overall most-recent purchase
                 date found in the data set
                 (smaller value = “more recent”).
   –  Frequency: count of delivered orders per customer.
   –  Monetary : total amount paid (sum of all payment_value
                 lines) for those delivered orders.

   Each customer receives a 4-level score (1 = worst … 4 = best)
   for R, F and M based on quartiles:

        • R-rank : NTILE(4) over recency_days ASC
                   score = 5 – R-rank   (so most-recent ⇒ 4)
        • F-rank : NTILE(4) over frequency DESC
                   score = 5 – F-rank   (so most-frequent ⇒ 4)
        • M-rank : NTILE(4) over monetary  DESC
                   score = 5 – M-rank   (so highest spend ⇒ 4)

   SEGMENT DEFINITION (examples)
        Champions        : R=4 AND F=4 AND M=4
        Loyal_Customers  : R≥3 AND F≥3 (but not Champions)
        Potential_Loyal  : R=4 AND F≤2
        At_Risk          : R≤2 AND F≥3
        Others           : all remaining combinations

   The query below calculates, for every segment, the mean of each
   customer’s “average sales per order” (monetary ÷ frequency) and
   reports how it differs among segments.
---------------------------------------------------------------- */

WITH delivered_orders AS (
    SELECT
        o."order_id",
        o."customer_id",
        o."order_purchase_timestamp"
    FROM "orders" o
    WHERE o."order_status" = 'delivered'
),
order_totals AS (          -- total paid per order
    SELECT
        op."order_id",
        SUM(op."payment_value") AS order_total_value
    FROM "order_payments" op
    GROUP BY op."order_id"
),
customer_orders AS (       -- link orders to customer_unique_id
    SELECT
        c."customer_unique_id",
        d."order_id",
        d."order_purchase_timestamp",
        COALESCE(ot.order_total_value,0) AS order_total_value
    FROM delivered_orders d
    JOIN "customers"  c  ON c."customer_id" = d."customer_id"
    LEFT JOIN order_totals ot ON ot."order_id" = d."order_id"
),
rfm_base AS (              -- basic R, F, M per customer
    SELECT
        customer_unique_id,
        MAX(order_purchase_timestamp)              AS last_purchase,
        COUNT(order_id)                            AS frequency,
        SUM(order_total_value)                     AS monetary
    FROM customer_orders
    GROUP BY customer_unique_id
),
max_date AS (              -- most-recent purchase in the whole set
    SELECT MAX(order_purchase_timestamp) AS max_purchase_date
    FROM delivered_orders
),
rfm_rec AS (               -- add Recency in days
    SELECT
        b.*,
        CAST(julianday((SELECT max_purchase_date FROM max_date))
             - julianday(b.last_purchase) AS INTEGER) AS recency_days
    FROM rfm_base b
),
rfm_ranked AS (            -- assign quartile ranks
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recency_days ASC)  AS r_rank,
        NTILE(4) OVER (ORDER BY frequency DESC)    AS f_rank,
        NTILE(4) OVER (ORDER BY monetary  DESC)    AS m_rank
    FROM rfm_rec
),
rfm_scored AS (            -- convert ranks to 4-level scores
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        (5 - r_rank) AS r_score,  -- recent = high score
        (5 - f_rank) AS f_score,  -- frequent = high score
        (5 - m_rank) AS m_score   -- high spend = high score
    FROM rfm_ranked
),
customer_segment AS (      -- map to business-friendly segments
    SELECT
        *,
        CASE
            WHEN r_score = 4 AND f_score = 4 AND m_score = 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3                THEN 'Loyal_Customers'
            WHEN r_score = 4  AND f_score <= 2                THEN 'Potential_Loyal'
            WHEN r_score <= 2 AND f_score >= 3                THEN 'At_Risk'
            ELSE                                                   'Others'
        END AS segment
    FROM rfm_scored
),
customer_avg_sale AS (     -- average sales per order for each customer
    SELECT
        customer_unique_id,
        segment,
        monetary * 1.0 / frequency AS avg_sales_per_order
    FROM customer_segment
)

SELECT
    segment,
    ROUND(AVG(avg_sales_per_order), 4) AS segment_avg_sale_per_order,
    COUNT(*)                           AS customers_in_segment
FROM customer_avg_sale
GROUP BY segment
ORDER BY segment_avg_sale_per_order DESC;