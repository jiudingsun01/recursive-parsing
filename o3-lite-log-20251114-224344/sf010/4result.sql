SELECT
    "DATE",
    ROUND(SUM("VALUE"), 4) AS "CUMULATIVE_NEAR_DEFAULT_RATIO"
FROM US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_TIMESERIES
WHERE
      "GEO_ID" = 'geoId/06'                         -- California
  AND "DATE" BETWEEN '2023-01-01' AND '2023-12-31'  -- only 2023
  AND (
         "VARIABLE" ILIKE '%90_to_180_Days_Past_Due_Date%'  -- 90-180 days past due
      OR "VARIABLE" ILIKE '%in_Forbearance%'               -- in forbearance
      OR "VARIABLE" ILIKE '%in_Foreclosure%'               -- in foreclosure process
      OR "VARIABLE" ILIKE '%in_Bankruptcy%'                -- in bankruptcy
      OR "VARIABLE" ILIKE '%Deed%Lieu%'                     -- deed-in-lieu
      )
GROUP BY
    "DATE"
ORDER BY
    "DATE";