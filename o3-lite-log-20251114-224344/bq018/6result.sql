WITH us_daily AS (
    SELECT
        date,
        new_confirmed
    FROM
        `bigquery-public-data.covid19_open_data.covid19_open_data`
    WHERE
        location_key = 'US'                 -- United States (country–level row)
        AND date BETWEEN '2020-03-01' AND '2020-04-30'   -- March 1 – April 30, 2020
)

SELECT
    FORMAT_DATE('%m-%d', date) AS day_mm_dd
FROM
    us_daily
ORDER BY
    new_confirmed DESC      -- highest daily increase (“growth rate”)
LIMIT 1;