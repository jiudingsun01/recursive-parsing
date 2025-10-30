SELECT
  EXTRACT(MONTH FROM end_date) AS month,
  ROUND(SUM(CASE WHEN subscriber_type = 'Customer' THEN duration_sec ELSE 0 END) / 60 / 1000, 3) AS customer_minutes_thousands,
  ROUND(SUM(CASE WHEN subscriber_type = 'Subscriber' THEN duration_sec ELSE 0 END) / 60 / 1000, 3) AS subscriber_minutes_thousands
FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips`
WHERE EXTRACT(YEAR FROM end_date) = 2017
GROUP BY month
ORDER BY month