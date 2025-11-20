WITH jan2022 AS (
    /* 1.  All distinct insertion days for every country in January 2022 */
    SELECT 
        country_code_2,
        DATE(insert_date) AS insert_day
    FROM cities
    WHERE DATE(insert_date) BETWEEN '2022-01-01' AND '2022-01-31'
    GROUP BY country_code_2, DATE(insert_date)
),
country_with_nine_days AS (
    /* 2.  Country (code) that has exactly nine different insertion days */
    SELECT country_code_2
    FROM jan2022
    GROUP BY country_code_2
    HAVING COUNT(*) = 9
    LIMIT 1                -- if several, keep just one
),
ordered_days AS (
    /* 3.  Order that country’s nine days and number them */
    SELECT 
        insert_day,
        ROW_NUMBER() OVER (ORDER BY insert_day) AS rn
    FROM jan2022
    WHERE country_code_2 = (SELECT country_code_2 FROM country_with_nine_days)
),
grouped_runs AS (
    /* 4.  Identify consecutive-day runs via (row_number – day_index) trick */
    SELECT 
        insert_day,
        rn - CAST(julianday(insert_day) AS INTEGER) AS grp_key
    FROM ordered_days
),
runs AS (
    /* 5.  Build all consecutive-day spans and pick the longest */
    SELECT 
        grp_key,
        MIN(insert_day) AS span_start,
        MAX(insert_day) AS span_end,
        COUNT(*)        AS span_len
    FROM grouped_runs
    GROUP BY grp_key
),
longest_run AS (
    SELECT *
    FROM runs
    ORDER BY span_len DESC, span_start
    LIMIT 1
),
rows_in_longest_run AS (
    /* 6.  All city rows for the country during that longest consecutive span */
    SELECT *
    FROM cities
    WHERE country_code_2 = (SELECT country_code_2 FROM country_with_nine_days)
      AND DATE(insert_date) BETWEEN (SELECT span_start FROM longest_run)
                                AND (SELECT span_end   FROM longest_run)
),
totals AS (
    /* 7.  Count total rows and capital rows within the span */
    SELECT 
        COUNT(*)                                   AS total_rows,
        SUM(CASE WHEN capital = 1 THEN 1 ELSE 0 END) AS capital_rows
    FROM rows_in_longest_run
)
SELECT 
    cc.country_name                                         AS country,
    lr.span_start                                           AS span_start,
    lr.span_end                                             AS span_end,
    lr.span_len                                             AS consecutive_days,
    ROUND(1.0 * t.capital_rows / t.total_rows, 4)           AS capital_entry_proportion
FROM longest_run  AS lr
CROSS JOIN totals t
JOIN cities_countries cc
  ON cc.country_code_2 = (SELECT country_code_2 FROM country_with_nine_days);