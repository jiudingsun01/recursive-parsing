SELECT
    t."DATE",
    ROUND(SUM(t."VALUE"), 4) AS "CUMULATIVE_NEAR_DEFAULT_RATIO"
FROM US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_TIMESERIES t
JOIN US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_ATTRIBUTES a
  ON t."VARIABLE" = a."VARIABLE"
WHERE t."GEO_ID" = 'geoId/06'                       -- California
  AND t."DATE" >= '2023-01-01'
  AND t."DATE" <  '2024-01-01'
  AND (
        a."VARIABLE_GROUP" IN ('Percent 90 to 180 Days Past Due Date',
                               'Percent 90 or More Days Past Due Date',
                               'Percent in Forbearance')
        OR a."VARIABLE_GROUP" ILIKE 'Percent in Foreclosure%'
        OR a."VARIABLE_GROUP" ILIKE 'Percent in %Bankruptcy%'
        OR a."VARIABLE_GROUP" ILIKE 'Percent in %Deed%'
      )
GROUP BY t."DATE"
ORDER BY t."DATE";