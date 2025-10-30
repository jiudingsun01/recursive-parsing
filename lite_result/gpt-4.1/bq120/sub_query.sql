SELECT
  FIPS AS county_fips,
  SUM(SNAP_All_Participation_Households) AS total_snap_participating_households
FROM
  `bigquery-public-data.sdoh_snap_enrollment.snap_enrollment`
WHERE
  Date = '2017-01-01'
  AND SNAP_All_Participation_Households IS NOT NULL
  AND SNAP_All_Participation_Households > 0
GROUP BY
  FIPS