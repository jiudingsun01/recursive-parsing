WITH user_age AS (
  -- 1. Calculate each user's age as of 2017-01-01
  SELECT
    user_id,
    (
      CAST(strftime('%Y', '2017-01-01') AS INTEGER) 
      - CAST(strftime('%Y', birth_date) AS INTEGER)
      - CASE WHEN strftime('%m-%d', '2017-01-01') < strftime('%m-%d', birth_date) THEN 1 ELSE 0 END
    ) AS age
  FROM mst_users
),
age_bucket AS (
  -- 2. Assign each user to an age category
  SELECT
    user_id,
    CASE
      WHEN age BETWEEN 20 AND 29 THEN '20s'
      WHEN age BETWEEN 30 AND 39 THEN '30s'
      WHEN age BETWEEN 40 AND 49 THEN '40s'
      WHEN age BETWEEN 50 AND 59 THEN '50s'
      ELSE 'others'
    END AS age_category
  FROM user_age
)
-- 3. Count users in each age category
SELECT
  age_category,
  COUNT(*) AS user_count
FROM age_bucket
GROUP BY age_category
ORDER BY
  CASE age_category
    WHEN '20s' THEN 1
    WHEN '30s' THEN 2
    WHEN '40s' THEN 3
    WHEN '50s' THEN 4
    ELSE 5
  END;