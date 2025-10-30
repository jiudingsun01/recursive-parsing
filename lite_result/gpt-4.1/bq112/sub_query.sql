WITH allegheny_county_fips AS (
  SELECT county_fips_code
  FROM `bigquery-public-data.geo_us_boundaries.counties`
  WHERE state_fips_code = "42" AND LOWER(county_name) = "allegheny"
  LIMIT 1
),
qcew_1998 AS (
  SELECT
    '1998' AS year,
    SUM(avg_wkly_wage_10_total_all_industries) / 4 AS avg_annual_wage
  FROM (
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.1998_q1` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.1998_q2` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.1998_q3` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.1998_q4` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
  )
),
qcew_2017 AS (
  SELECT
    '2017' AS year,
    SUM(avg_wkly_wage_10_total_all_industries) / 4 AS avg_annual_wage
  FROM (
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.2017_q1` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.2017_q2` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.2017_q3` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
    UNION ALL
    SELECT avg_wkly_wage_10_total_all_industries FROM `bigquery-public-data.bls_qcew.2017_q4` WHERE area_fips = (SELECT county_fips_code FROM allegheny_county_fips)
  )
),
cpi_codes AS (
  SELECT DISTINCT area_code, item_code
  FROM `bigquery-public-data.bls.cpi_u`
  WHERE
    LOWER(area_name) LIKE "%pittsburgh%" AND
    LOWER(item_name) = "all items"
),
cpi_1998 AS (
  SELECT
    '1998' AS year,
    value AS annual_cpi
  FROM `bigquery-public-data.bls.cpi_u`
  WHERE
    year = 1998
    AND period = "M13"
    AND area_code = (SELECT area_code FROM cpi_codes LIMIT 1)
    AND item_code = (SELECT item_code FROM cpi_codes LIMIT 1)
  LIMIT 1
),
cpi_2017 AS (
  SELECT
    '2017' AS year,
    value AS annual_cpi
  FROM `bigquery-public-data.bls.cpi_u`
  WHERE
    year = 2017
    AND period = "M13"
    AND area_code = (SELECT area_code FROM cpi_codes LIMIT 1)
    AND item_code = (SELECT item_code FROM cpi_codes LIMIT 1)
  LIMIT 1
)
SELECT
  q.year,
  q.avg_annual_wage,
  cpi.annual_cpi
FROM (
  SELECT * FROM qcew_1998
  UNION ALL
  SELECT * FROM qcew_2017
) q
LEFT JOIN (
  SELECT * FROM cpi_1998
  UNION ALL
  SELECT * FROM cpi_2017
) cpi
ON q.year = cpi.year
ORDER BY q.year