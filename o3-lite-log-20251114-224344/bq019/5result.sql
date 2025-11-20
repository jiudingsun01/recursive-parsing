WITH drg_rank AS (   -- 1. DRG with the most total discharges
  SELECT
    drg_definition,
    SUM(total_discharges) AS total_discharges_overall
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY drg_definition
  ORDER BY total_discharges_overall DESC
  LIMIT 1
),

city_rank AS (       -- 2. Top-3 cities (by discharges) for that DRG
  SELECT
    ic.provider_city                 AS city,
    SUM(ic.total_discharges)         AS city_total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014` AS ic
  JOIN drg_rank AS d
    ON ic.drg_definition = d.drg_definition
  GROUP BY ic.provider_city
  ORDER BY city_total_discharges DESC
  LIMIT 3
),

city_weighted_pay AS ( -- 3. Weighted-average total payments for each of the top-3 cities
  SELECT
    ic.provider_city AS city,
    SUM(ic.average_total_payments * ic.total_discharges)
      / SUM(ic.total_discharges)    AS weighted_avg_total_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014` AS ic
  JOIN drg_rank AS d
    ON ic.drg_definition = d.drg_definition
  JOIN city_rank AS c
    ON ic.provider_city = c.city
  GROUP BY ic.provider_city
)

SELECT
  d.drg_definition                    AS drg_definition_with_most_discharges,
  cwp.city,
  ROUND(cwp.weighted_avg_total_payments, 4) AS weighted_avg_total_payments
FROM city_weighted_pay AS cwp
JOIN city_rank        AS cr USING (city)
CROSS JOIN drg_rank   AS d
ORDER BY cr.city_total_discharges DESC;