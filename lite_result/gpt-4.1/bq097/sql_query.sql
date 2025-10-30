SELECT
  GeoName,
  (MAX(CASE WHEN EXTRACT(YEAR FROM Year) = 2017 THEN Earnings_per_job_avg END) -
   MIN(CASE WHEN EXTRACT(YEAR FROM Year) = 2012 THEN Earnings_per_job_avg END)) AS avg_earnings_per_job_increase
FROM
  `bigquery-public-data.sdoh_bea_cainc30.fips`
WHERE
  RIGHT(GeoName, 3) = ', MA'
  AND EXTRACT(YEAR FROM Year) IN (2012, 2017)
GROUP BY
  GeoName
HAVING
  MIN(CASE WHEN EXTRACT(YEAR FROM Year) = 2012 THEN Earnings_per_job_avg END) IS NOT NULL
  AND MAX(CASE WHEN EXTRACT(YEAR FROM Year) = 2017 THEN Earnings_per_job_avg END) IS NOT NULL
ORDER BY
  avg_earnings_per_job_increase DESC