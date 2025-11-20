WITH user_ages AS (
  /* 1. Calculate current age (integer years) for every user */
  SELECT
    user_id,
    CAST( (julianday('now') - julianday(birth_date)) / 365.25 AS INTEGER ) AS age
  FROM mst_users
),
age_buckets AS (
  /* 2. Translate the age into required buckets */
  SELECT
    CASE
      WHEN age BETWEEN 20 AND 29 THEN '20s'
      WHEN age BETWEEN 30 AND 39 THEN '30s'
      WHEN age BETWEEN 40 AND 49 THEN '40s'
      WHEN age BETWEEN 50 AND 59 THEN '50s'
      ELSE 'others'
    END AS age_category
  FROM user_ages
)
SELECT
  age_category,
  COUNT(*) AS user_count
FROM age_buckets
GROUP BY age_category
ORDER BY
  CASE age_category 
       WHEN '20s' THEN 1
       WHEN '30s' THEN 2
       WHEN '40s' THEN 3
       WHEN '50s' THEN 4
       ELSE 5
  END;