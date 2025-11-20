WITH insured_vars AS (
    SELECT DISTINCT "VARIABLE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE UPPER("VARIABLE_NAME") LIKE '%INSURED%'
      AND UPPER("VARIABLE_NAME") LIKE '%ESTIMATED%'
      AND UPPER("UNIT")       LIKE '%PERCENT%'
), asset_vars AS (
    SELECT DISTINCT "VARIABLE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE UPPER("VARIABLE_NAME") LIKE '%TOTAL ASSETS%'
), insured_pct_2022 AS (
    SELECT
        "ID_RSSD",
        -- value is a percent (e.g., 63.4 = 63.4 %)
        "VALUE"                                              AS insured_percent
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES
    WHERE "DATE"       = '2022-12-31'
      AND "VARIABLE"   IN (SELECT "VARIABLE" FROM insured_vars)
), assets_2022 AS (
    SELECT
        "ID_RSSD",
        "VALUE"                                              AS total_assets_usd
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES
    WHERE "DATE"       = '2022-12-31'
      AND "VARIABLE"   IN (SELECT "VARIABLE" FROM asset_vars)
), bank_entities AS (
    SELECT
        "ID_RSSD",
        "NAME"                                               AS bank_name
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES
    WHERE "CATEGORY"   = 'Bank'
      AND "IS_ACTIVE"  = TRUE
)
SELECT
    b.bank_name,
    ROUND( 1 - (i.insured_percent / 100), 4)                AS percent_uninsured
FROM assets_2022        a
JOIN insured_pct_2022   i   ON a."ID_RSSD" = i."ID_RSSD"
JOIN bank_entities      b   ON a."ID_RSSD" = b."ID_RSSD"
WHERE a.total_assets_usd > 10000000000                      -- > $10 billion assets
ORDER BY percent_uninsured DESC
LIMIT 10;