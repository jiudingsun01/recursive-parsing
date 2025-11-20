WITH user_age AS (
  SELECT
    user_id,
    /* calculate age in years */
    CAST( (strftime('%Y%m%d', 'now') - strftime('%Y%m%d', birth_date)) / 10000 AS INTEGER ) AS age
  FROM mst_users
),
age_category AS (
  SELECT
    user_id,
    CASE
      WHEN age BETWEEN 20 AND 29 THEN '20s'
      WHEN age BETWEEN 30 AND 39 THEN '30s'
      WHEN age BETWEEN 40 AND 49 THEN '40s'
      WHEN age BETWEEN 50 AND 59 THEN '50s'
      ELSE 'others'
    END AS age_group
  FROM user_age
)
SELECT
  age_group,
  COUNT(*) AS user_count
FROM age_category
GROUP BY age_group
ORDER BY age_group;