WITH insured_pct AS (  -- % of assets that are insured (estimated)
    SELECT
        t."ID_RSSD",
        CASE
            WHEN t."VALUE" > 1 THEN t."VALUE" / 100            -- convert 0-100 scale to 0-1
            ELSE t."VALUE"                                     -- already 0-1 scale
        END AS insured_ratio
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES a
      ON t."VARIABLE" = a."VARIABLE"
    WHERE t."DATE" = '2022-12-31'
      AND LOWER(a."VARIABLE_NAME") LIKE '%insured (estimated)%'
      AND LOWER(a."VARIABLE_NAME") LIKE '%insured%'            -- ensures we pick the correct variable
),

assets_q4_2022 AS (      -- total assets as of 2022-12-31
    SELECT
        t."ID_RSSD",
        CAST(t."VALUE" AS FLOAT) AS total_assets_usd
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES a
      ON t."VARIABLE" = a."VARIABLE"
    WHERE t."DATE" = '2022-12-31'
      AND LOWER(a."VARIABLE_NAME") LIKE '%total assets%'       -- variable capturing total assets
      AND a."UNIT" = 'USD'
),

active_banks AS (        -- list of active banks
    SELECT
        "ID_RSSD",
        "NAME" AS bank_name
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES
    WHERE "CATEGORY" = 'Bank'
      AND "IS_ACTIVE" = TRUE
)

SELECT
    ab.bank_name                          AS "BANK_NAME",
    ROUND((1 - ip.insured_ratio) * 100, 4) AS "PERCENT_UNINSURED_ASSETS"
FROM active_banks ab
JOIN insured_pct      ip ON ab."ID_RSSD" = ip."ID_RSSD"
JOIN assets_q4_2022   at ON ab."ID_RSSD" = at."ID_RSSD"
WHERE at.total_assets_usd > 10000000000          -- > $10 billion
ORDER BY "PERCENT_UNINSURED_ASSETS" DESC
LIMIT 10;