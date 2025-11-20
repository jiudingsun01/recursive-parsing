WITH near_default_vars AS (   -- identify all relevant variables
    SELECT "VARIABLE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_ATTRIBUTES
    WHERE      "VARIABLE_GROUP" IN ('Percent 90 to 180 Days Past Due Date','Percent in Forbearance')
           OR  "VARIABLE_GROUP" ILIKE '%Foreclosure%'
           OR  "VARIABLE_GROUP" ILIKE '%Bankruptcy%'
           OR  "VARIABLE_GROUP" ILIKE '%Deed%'          -- captures Deed-in-Lieu wording
),
near_default_state AS (       -- pull California observations in 2023
    SELECT
        t."DATE",
        t."VALUE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_TIMESERIES t
    JOIN near_default_vars v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."GEO_ID" = 'geoId/06'                       -- California
      AND t."DATE" >= '2023-01-01'
      AND t."DATE" <  '2024-01-01'
)
SELECT
    "DATE",
    ROUND(SUM("VALUE"), 4) AS "CUMULATIVE_RATIO"
FROM near_default_state
GROUP BY "DATE"
ORDER BY "DATE";