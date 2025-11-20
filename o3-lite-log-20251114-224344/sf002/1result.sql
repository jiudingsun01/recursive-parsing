WITH insured_pct AS (
    /*  Pull the estimated percentage of insured assets for 12-31-2022  */
    SELECT
        CAST(t."ID_RSSD" AS NUMBER)      AS "ID_RSSD",
        t."VALUE"                        AS "PCT_INSURED"
    FROM  FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES  t
    JOIN  FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES  a
          ON t."VARIABLE" = a."VARIABLE"
    WHERE a."VARIABLE_NAME" ILIKE '%Insured (Estimated)%'
      AND t."DATE" = '2022-12-31'
), 
total_assets AS (
    /*  Pull total-asset values for the same date  */
    SELECT
        CAST(t."ID_RSSD" AS NUMBER)      AS "ID_RSSD",
        t."VALUE"                        AS "ASSETS_USD"
    FROM  FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES  t
    JOIN  FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES  a
          ON t."VARIABLE" = a."VARIABLE"
    WHERE a."VARIABLE_NAME" ILIKE '%Total Asset%'
      AND t."DATE" = '2022-12-31'
), 
active_banks AS (
    /*  Restrict to currently-active banks  */
    SELECT
        e."ID_RSSD",
        e."NAME"
    FROM  FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES  e
    WHERE e."CATEGORY"  = 'Bank'
      AND e."IS_ACTIVE" = TRUE
)
SELECT
    ab."NAME"                                            AS "BANK_NAME",
    ROUND(1 - ip."PCT_INSURED", 4)                       AS "UNINSURED_ASSET_PCT"
FROM          active_banks   ab
JOIN insured_pct   ip  ON ip."ID_RSSD" = ab."ID_RSSD"
JOIN total_assets  ta  ON ta."ID_RSSD" = ab."ID_RSSD"
WHERE ta."ASSETS_USD" > 10000000000       -- > $10 billion
ORDER BY "UNINSURED_ASSET_PCT" DESC
LIMIT 10;