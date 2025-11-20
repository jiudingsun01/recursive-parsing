WITH delivered_orders AS (
    SELECT 
        order_id,
        DATE(order_purchase_timestamp) AS purchase_date
    FROM olist_orders
    WHERE order_status = 'delivered'
),
yearly_delivered AS (
    SELECT 
        STRFTIME('%Y', purchase_date) AS yr,
        COUNT(*) AS delivered_cnt
    FROM delivered_orders
    WHERE STRFTIME('%Y', purchase_date) IN ('2016', '2017', '2018')
    GROUP BY yr
),
min_year AS (
    SELECT yr
    FROM yearly_delivered
    ORDER BY delivered_cnt ASC, yr ASC
    LIMIT 1
),
monthly_delivered AS (
    SELECT 
        STRFTIME('%m', purchase_date) AS mn,
        COUNT(*) AS monthly_cnt
    FROM delivered_orders
    WHERE STRFTIME('%Y', purchase_date) = (SELECT yr FROM min_year)
    GROUP BY mn
)
SELECT 
    MAX(monthly_cnt) AS highest_monthly_delivered_orders_volume
FROM monthly_delivered;