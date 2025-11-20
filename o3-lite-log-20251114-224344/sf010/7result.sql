SELECT
    t."DATE",
    ROUND(SUM(t."VALUE"), 4) AS "CUMULATIVE_NEAR_DEFAULT_RATIO"
FROM
    US_REAL_ESTATE.CYBERSYN.FHFA_MORTGAGE_PERFORMANCE_TIMESERIES AS t
WHERE
        t."GEO_ID" = 'geoId/06'              -- California
    AND YEAR(t."DATE") = 2023               -- only dates in 2023
    AND t."VALUE" IS NOT NULL               -- exclude suppressed / null values
    AND (
            t."VARIABLE" ILIKE '%90_to_180_Days_Past_Due_Date%'  -- 90–180 days past due
         OR t."VARIABLE" ILIKE '%in_Forbearance%'                -- in forbearance
         OR t."VARIABLE" ILIKE '%in_Foreclosure%'                -- in foreclosure
         OR t."VARIABLE" ILIKE '%in_Bankruptcy%'                 -- in bankruptcy
         OR t."VARIABLE" ILIKE '%Deed-in-Lieu%'                  -- deed-in-lieu
        )
GROUP BY
    t."DATE"
ORDER BY
    t."DATE";