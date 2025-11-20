WITH age_base AS (
  /* 1) Calculate each user’s current age (in completed years)              */
  SELECT
    user_id,
    -- Age = current year − birth year − (has birthday occurred yet this year?)
    (CAST(strftime('%Y','now') AS INTEGER) 
     - CAST(strftime('%Y', "birth_date") AS INTEGER)
     - CASE 
         WHEN strftime('%m-%d','now') < strftime('%m-%d', "birth_date") THEN 1 
         ELSE 0 
       END
    ) AS age
  FROM mst_users
  WHERE "birth_date" IS NOT NULL
),
age_grouped AS (
  /* 2) Map each age to the required decade bucket                         */
  SELECT
    CASE
      WHEN age BETWEEN 20 AND 29 THEN '20s'
      WHEN age BETWEEN 30 AND 39 THEN '30s'
      WHEN age BETWEEN 40 AND 49 THEN '40s'
      WHEN age BETWEEN 50 AND 59 THEN '50s'
      ELSE 'others'
    END AS age_category
  FROM age_base
)
-- 3) Count users in each age category
SELECT
  age_category,
  COUNT(*) AS user_count
FROM age_grouped
GROUP BY age_category
ORDER BY age_category;