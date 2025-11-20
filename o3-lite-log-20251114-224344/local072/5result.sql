WITH jan22 AS (           -- all city rows from Jan-2022
    SELECT city_id,
           city_name,
           country_code_2,
           capital,
           DATE(insert_date)      AS dte
    FROM   cities
    WHERE  insert_date BETWEEN '2022-01-01' AND '2022-01-31'
),
-- countries that have data on exactly nine different January-2022 days
nine_day_countries AS (
    SELECT country_code_2
    FROM   jan22
    GROUP  BY country_code_2
    HAVING COUNT(DISTINCT dte) = 9
    LIMIT  1                  -- there is only one such country
),
-- all distinct days for that country in chronological order
country_days AS (
    SELECT dte,
           ROW_NUMBER() OVER (ORDER BY dte)               AS rn,
           JULIANDAY(dte) - ROW_NUMBER() OVER (ORDER BY dte) AS grp
    FROM   jan22
    WHERE  country_code_2 = (SELECT country_code_2 FROM nine_day_countries)
    GROUP  BY dte
),
-- longest run of consecutive days
longest_run AS (
    SELECT grp,
           MIN(dte) AS start_date,
           MAX(dte) AS end_date,
           COUNT(*) AS span_days
    FROM   country_days
    GROUP  BY grp
    ORDER  BY span_days DESC
    LIMIT  1
),
-- every city-row that falls inside that longest consecutive period
period_rows AS (
    SELECT j.*
    FROM   jan22 j
    JOIN   longest_run r
           ON j.dte BETWEEN r.start_date AND r.end_date
    WHERE  j.country_code_2 = (SELECT country_code_2 FROM nine_day_countries)
),
-- final statistics
stats AS (
    SELECT ctry.country_name                    AS country,
           r.start_date,
           r.end_date,
           COUNT(*)                             AS total_rows,
           SUM(CASE WHEN capital = 1 THEN 1 END) AS capital_rows
    FROM   period_rows
    CROSS  JOIN longest_run  r
    JOIN   cities_countries  ctry
           ON ctry.country_code_2 = (SELECT country_code_2 FROM nine_day_countries)
)
SELECT country,
       start_date,
       end_date,
       total_rows,
       capital_rows,
       ROUND(1.0*capital_rows/total_rows,4) AS proportion_capital
FROM   stats;