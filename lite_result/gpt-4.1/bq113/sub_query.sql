WITH combined_construction AS (
  SELECT
    area_fips,
    '2000' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2000_q1`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2000' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2000_q2`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2000' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2000_q3`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2000' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2000_q4`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2018' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2018_q1`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2018' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2018_q2`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2018' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2018_q3`
  WHERE area_fips LIKE '49%'
  UNION ALL
  SELECT
    area_fips,
    '2018' AS year,
    COALESCE(month3_emplvl_1012_construction, month3_emplvl_23_construction) AS construction_emplvl
  FROM `bigquery-public-data.bls_qcew.2018_q4`
  WHERE area_fips LIKE '49%'
)
SELECT
  area_fips,
  year,
  AVG(construction_emplvl) AS avg_construction_emplvl_month3
FROM combined_construction
GROUP BY area_fips, year
ORDER BY area_fips, year