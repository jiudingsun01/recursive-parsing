-- Top 10 active banks (assets > $10 B) with the highest share of uninsured assets 
-- as of 2022-12-31.  “% Uninsured Assets” = 1 – “% Insured (Estimated)”.

WITH insured_var AS (   -- find the code for “% Insured (Estimated)” (quarterly series)
    SELECT "VARIABLE" AS insured_variable
    FROM   FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE  LOWER("VARIABLE_NAME") LIKE '%insured (estimated)%'
      AND  UPPER("FREQUENCY")     = 'QUARTERLY'
    LIMIT  1
),
asset_var AS (          -- find the code for “Total Assets” (quarterly series)
    SELECT "VARIABLE" AS asset_variable
    FROM   FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE  LOWER("VARIABLE_NAME") LIKE '%total assets%'
      AND  UPPER("FREQUENCY")     = 'QUARTERLY'
    LIMIT  1
),

insured_values AS (     -- pull the insured-percentage values for 2022-12-31
    SELECT  T."ID_RSSD",
            T."VALUE" AS insured_pct
    FROM    FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES T
    JOIN    insured_var V
      ON    T."VARIABLE" = V.insured_variable
    WHERE   T."DATE" = '2022-12-31'
),

asset_values AS (       -- pull the total-asset values for 2022-12-31
    SELECT  T."ID_RSSD",
            T."VALUE" AS total_assets
    FROM    FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES T
    JOIN    asset_var A
      ON    T."VARIABLE" = A.asset_variable
    WHERE   T."DATE" = '2022-12-31'
),

combined AS (           -- merge insured %, calculate uninsured %, keep only large banks
    SELECT  iv."ID_RSSD",
            iv.insured_pct,
            1 - iv.insured_pct         AS uninsured_pct,
            av.total_assets
    FROM    insured_values iv
    JOIN    asset_values  av
      ON    iv."ID_RSSD" = av."ID_RSSD"
)

SELECT  e."NAME"                              AS "BANK_NAME",
        ROUND(c.uninsured_pct, 4)             AS "PCT_UNINSURED_ASSETS"
FROM    combined c
JOIN    FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES e
  ON    e."ID_RSSD" = c."ID_RSSD"
WHERE   e."IS_ACTIVE" = TRUE
  AND   c.total_assets > 10000000000          -- > $10 B
ORDER BY c.uninsured_pct DESC
LIMIT 10;