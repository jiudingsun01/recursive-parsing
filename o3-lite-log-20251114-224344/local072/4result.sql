WITH
-- 1.  All January-2022 insertion days per country
jan_insert AS (
    SELECT 
        country_code_2,
        DATE(insert_date) AS dt            -- keep only the date part
    FROM cities
    WHERE strftime('%Y-%m', insert_date) = '2022-01'
    GROUP BY country_code_2, dt
),

-- 2.  Country (only one) that has data on exactly 9 distinct January days
country_9 AS (
    SELECT country_code_2
    FROM jan_insert
    GROUP BY country_code_2
    HAVING COUNT(*) = 9
),

-- 3.  Prepare the list of those 9 dates and give each a running number
dates_seq AS (
    SELECT
        ji.country_code_2,
        ji.dt,
        ROW_NUMBER() OVER (PARTITION BY ji.country_code_2 ORDER BY ji.dt) AS rn
    FROM jan_insert ji
    JOIN country_9 c9
      ON c9.country_code_2 = ji.country_code_2
),

-- 4.  Identify consecutive-day groups (jd – rn stays constant within a run)
grouped AS (
    SELECT
        country_code_2,
        dt,
        rn,
        julianday(dt) - rn AS grp
    FROM dates_seq
),

-- 5.  Aggregate each consecutive run and keep its length
seq_agg AS (
    SELECT
        country_code_2,
        MIN(dt)  AS start_date,
        MAX(dt)  AS end_date,
        COUNT(*) AS consecutive_days
    FROM grouped
    GROUP BY country_code_2, grp
),

-- 6.  Pick the longest consecutive run for the country
longest AS (
    SELECT sa.*
    FROM seq_agg sa
    JOIN (
        SELECT country_code_2, MAX(consecutive_days) AS max_len
        FROM seq_agg
        GROUP BY country_code_2
    ) m
    ON  m.country_code_2 = sa.country_code_2
    AND m.max_len         = sa.consecutive_days
),

-- 7.  All city rows that fall within that longest consecutive period
period_entries AS (
    SELECT c.*
    FROM cities c
    JOIN longest l
      ON c.country_code_2 = l.country_code_2
     AND DATE(c.insert_date) BETWEEN l.start_date AND l.end_date
)

-- 8.  Final answer
SELECT
    cc.country_name,
    l.country_code_2              AS country_code,
    l.start_date,
    l.end_date,
    l.consecutive_days,
    ROUND( SUM(CASE WHEN pe.capital = 1 THEN 1 ELSE 0 END) * 1.0
           / COUNT(*), 4)         AS proportion_capital
FROM period_entries        pe
JOIN longest               l  ON l.country_code_2 = pe.country_code_2
LEFT JOIN cities_countries cc ON LOWER(cc.country_code_2) = LOWER(l.country_code_2)
GROUP BY
    l.country_code_2,
    l.start_date,
    l.end_date,
    l.consecutive_days;