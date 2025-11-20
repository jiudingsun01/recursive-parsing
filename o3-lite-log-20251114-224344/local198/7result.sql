WITH country_counts AS (
    SELECT Country,
           COUNT(*) AS num_customers
    FROM customers
    GROUP BY Country
),
country_sales AS (
    SELECT c.Country,
           SUM(i.Total) AS total_sales
    FROM customers  c
    JOIN invoices   i ON i.CustomerId = c.CustomerId
    JOIN country_counts cc 
         ON cc.Country = c.Country
        AND cc.num_customers > 4          -- keep only countries with > 4 customers
    GROUP BY c.Country
),
ordered_sales AS (
    SELECT total_sales,
           ROW_NUMBER() OVER (ORDER BY total_sales)        AS rn,
           COUNT(*)   OVER ()                              AS cnt
    FROM country_sales
)
SELECT ROUND(AVG(total_sales), 4) AS median_total_sales
FROM   ordered_sales
WHERE  rn IN ( (cnt + 1) / 2,        -- middle row for odd count
               (cnt + 2) / 2 );      -- two middle rows for even count