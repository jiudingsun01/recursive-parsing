WITH company_max_increase AS (
  SELECT
    company,
    monthly_increase,
    earlier_month,
    later_month,
    ROW_NUMBER() OVER (PARTITION BY company ORDER BY monthly_increase DESC, earlier_month, later_month) AS rn
  FROM
    `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_013329_4bc7416e`
  WHERE
    earlier_month BETWEEN 1 AND 11
    AND later_month BETWEEN 2 AND 12
  -- Both months must be in 2018 and consecutive
    AND later_month = earlier_month + 1
)
SELECT
  company,
  monthly_increase AS largest_monthly_increase,
  earlier_month,
  later_month
FROM (
  SELECT
    company,
    monthly_increase,
    earlier_month,
    later_month,
    ROW_NUMBER() OVER (ORDER BY monthly_increase DESC, company) AS overall_rn
  FROM
    company_max_increase
  WHERE
    rn = 1
)
WHERE
  overall_rn <= 3
ORDER BY
  largest_monthly_increase DESC, company