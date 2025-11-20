WITH outpatient_2014 AS (
  SELECT
    provider_id,
    SUM(average_total_payments) AS outpatient_total
  FROM
    `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  GROUP BY
    provider_id
),
inpatient_2014 AS (
  SELECT
    provider_id,
    SUM(average_total_payments) AS inpatient_total
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY
    provider_id
),
combined AS (
  SELECT
    COALESCE(o.provider_id, i.provider_id)           AS provider_id,
    IFNULL(o.outpatient_total, 0)                    AS outpatient_total,
    IFNULL(i.inpatient_total, 0)                     AS inpatient_total,
    IFNULL(o.outpatient_total, 0) + IFNULL(i.inpatient_total, 0) AS combined_total
  FROM
    outpatient_2014 AS o
  FULL OUTER JOIN
    inpatient_2014 AS i
  ON
    o.provider_id = i.provider_id
)
SELECT
  c.provider_id,
  h.hospital_name,
  c.outpatient_total,
  c.inpatient_total,
  c.combined_total
FROM
  combined AS c
LEFT JOIN
  `bigquery-public-data.cms_medicare.hospital_general_info` AS h
ON
  c.provider_id = h.provider_id
ORDER BY
  combined_total DESC
LIMIT 1;