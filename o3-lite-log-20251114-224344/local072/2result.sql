WITH jan_entries AS (
    -- 1.  All city records inserted in January 2022
    SELECT
        c.*,
        DATE(c.insert_date) AS ins_date
    FROM cities AS c
    WHERE substr(c.insert_date,1,7) = '2022-01'
),
country_nine_days AS (
    -- 2. Country (by 2-letter code) that has data on exactly 9 different days in Jan-2022
    SELECT country_code_2
    FROM jan_entries
    GROUP BY country_code_2
    HAVING COUNT(DISTINCT ins_date) = 9
    LIMIT 1            -- assume there is only one such country
),
country_dates AS (
    -- 3. Distinct insertion dates for that country in Jan-2022
    SELECT DISTINCT ins_date
    FROM jan_entries
    WHERE country_code_2 = (SELECT country_code_2 FROM country_nine_days)
),
seq AS (
    -- 4. Identify consecutive-day groups using (julian day − row_number) trick
    SELECT
        ins_date,
        julianday(ins_date)                                         AS jd,
        ROW_NUMBER() OVER (ORDER BY ins_date)                       AS rn,
        julianday(ins_date) - ROW_NUMBER() OVER (ORDER BY ins_date) AS grp
    FROM country_dates
),
runs AS (
    -- 5. For each consecutive run, get start, end, and length
    SELECT
        MIN(ins_date) AS start_date,
        MAX(ins_date) AS end_date,
        COUNT(*)      AS days_in_run
    FROM seq
    GROUP BY grp
),
longest_run AS (
    -- 6. Longest consecutive run in Jan-2022
    SELECT *
    FROM runs
    ORDER BY days_in_run DESC, start_date
    LIMIT 1
),
entries_in_run AS (
    -- 7. All city rows for target country within the longest run
    SELECT *
    FROM jan_entries
    WHERE country_code_2 = (SELECT country_code_2 FROM country_nine_days)
      AND ins_date BETWEEN (SELECT start_date FROM longest_run)
                       AND (SELECT end_date   FROM longest_run)
),
agg AS (
    -- 8. Aggregate counts for capital vs total
    SELECT
        (SELECT country_name
         FROM cities_countries
         WHERE country_code_2 = (SELECT country_code_2 FROM country_nine_days)
         LIMIT 1)                       AS country_name,
        (SELECT start_date FROM longest_run) AS run_start_date,
        (SELECT end_date   FROM longest_run) AS run_end_date,
        COUNT(*)                         AS total_entries,
        SUM(CASE WHEN capital = 1 THEN 1 ELSE 0 END) AS capital_entries
    FROM entries_in_run
)
-- 9. Final output with proportion of capital-city entries
SELECT
    country_name,
    run_start_date,
    run_end_date,
    total_entries,
    capital_entries,
    ROUND(1.0 * capital_entries / total_entries, 4) AS capital_entry_proportion
FROM agg;