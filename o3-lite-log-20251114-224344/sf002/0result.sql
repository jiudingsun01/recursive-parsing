WITH insured_var AS (   -- variable id for “% Insured (Estimated)”
    SELECT "VARIABLE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE UPPER("VARIABLE_NAME") LIKE '%INSURED (ESTIMATED)%'
      AND "UNIT" = 'Percent'
    LIMIT 1
),
asset_var AS (          -- variable id for total assets in USD
    SELECT "VARIABLE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE UPPER("VARIABLE_NAME") LIKE '%TOTAL ASSETS%'
      AND "UNIT" = 'USD'
    LIMIT 1
),
insured_data AS (       -- insured-percentage values for 2022-12-31
    SELECT CAST("ID_RSSD" AS NUMBER)     AS id_rssd,
           CAST("VALUE"   AS FLOAT)      AS insured_pct
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN insured_var v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."DATE" = '2022-12-31'
),
asset_data AS (         -- asset values for 2022-12-31
    SELECT CAST("ID_RSSD" AS NUMBER)     AS id_rssd,
           CAST("VALUE"   AS FLOAT)      AS assets_usd
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN asset_var v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."DATE" = '2022-12-31'
),
bank_info AS (          -- active banks
    SELECT "ID_RSSD",
           "NAME"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES
    WHERE "CATEGORY" = 'Bank'
      AND "IS_ACTIVE" = TRUE
)
SELECT
    b."NAME" AS "BANK_NAME",
    ROUND(
        CASE
            /* insured_pct may be 0-1 (ratio) or 0-100 (percent)    */
            WHEN i.insured_pct <= 1          THEN (1 - i.insured_pct) * 100
            ELSE 100 - i.insured_pct
        END
    , 4)        AS "PERCENT_UNINSURED_ASSETS"
FROM bank_info  b
JOIN insured_data i ON b."ID_RSSD" = i.id_rssd
JOIN asset_data   a ON b."ID_RSSD" = a.id_rssd
WHERE a.assets_usd > 10000000000      -- > $10 B
ORDER BY "PERCENT_UNINSURED_ASSETS" DESC
LIMIT 10;