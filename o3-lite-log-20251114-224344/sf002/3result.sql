WITH assets_2022q4 AS (  -- total assets as of 2022-12-31
    SELECT
        "ID_RSSD",
        "VALUE" AS "TOTAL_ASSETS_USD"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES
    WHERE "DATE" = '2022-12-31'
      AND "VARIABLE_NAME" ILIKE '%total asset%'
),
insured_pct_2022q4 AS (  -- % insured (estimated) as of 2022-12-31
    SELECT
        "ID_RSSD",
        "VALUE" AS "PCT_INSURED_EST"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES
    WHERE "DATE" = '2022-12-31'
      AND "VARIABLE_NAME" ILIKE '%insured (estimated)%'
),
active_banks AS (  -- filter to currently-active banks
    SELECT
        "ID_RSSD",
        "NAME" AS "BANK_NAME"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES
    WHERE "CATEGORY" = 'Bank'
      AND "IS_ACTIVE" = TRUE
)

SELECT
    ab."BANK_NAME",
    ROUND(1 - (ip."PCT_INSURED_EST" / 100), 4) AS "PCT_UNINSURED_ASSETS"
FROM active_banks           ab
JOIN assets_2022q4          a  ON ab."ID_RSSD" = a."ID_RSSD"
JOIN insured_pct_2022q4     ip ON ab."ID_RSSD" = ip."ID_RSSD"
WHERE a."TOTAL_ASSETS_USD" > 10000000000   -- > $10 billion
ORDER BY "PCT_UNINSURED_ASSETS" DESC
LIMIT 10;