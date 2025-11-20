WITH user_age AS (
  SELECT
      user_id,
      /* calculate age in years (floor of the difference in days / 365.25) */
      CAST( (julianday('now') - julianday(birth_date)) / 365.25 AS INTEGER ) AS age
  FROM
      mst_users
  WHERE
      birth_date IS NOT NULL
), age_band AS (
  SELECT
      CASE
          WHEN age BETWEEN 20 AND 29 THEN '20s'
          WHEN age BETWEEN 30 AND 39 THEN '30s'
          WHEN age BETWEEN 40 AND 49 THEN '40s'
          WHEN age BETWEEN 50 AND 59 THEN '50s'
          ELSE 'others'
      END AS age_category
  FROM
      user_age
)
SELECT
    age_category,
    COUNT(*) AS user_count
FROM
    age_band
GROUP BY
    age_category
ORDER BY
    age_category;