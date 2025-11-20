/*--------------------------------------------------------------------
Top 10 active U.S. banks (assets > $10 billion) as of 2022-12-31,
ranked by highest share of uninsured assets
--------------------------------------------------------------------*/
WITH insured_pct AS (   /* % Insured (Estimated) for 2022-12-31 */
    SELECT
        t."ID_RSSD",
        t."VALUE"                       AS insured_pct
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES a
          ON t."VARIABLE" = a."VARIABLE"
    WHERE LOWER(a."VARIABLE_NAME") LIKE '%insured (estimated)%'
      AND t."DATE" = '2022-12-31'
),
assets AS (             /* Total Assets for 2022-12-31 */
    SELECT
        t."ID_RSSD",
        t."VALUE"                       AS total_assets
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES t
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES a
          ON t."VARIABLE" = a."VARIABLE"
    WHERE LOWER(a."VARIABLE_NAME") LIKE '%total assets%'
      AND t."DATE" = '2022-12-31'
),
combined AS (           /* Merge, keep active banks with assets > $10B */
    SELECT
        e."NAME"                               AS bank_name,
        (1 - i.insured_pct)                    AS uninsured_pct,
        a.total_assets
    FROM insured_pct i
    JOIN assets a
      ON i."ID_RSSD" = a."ID_RSSD"
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES e
      ON i."ID_RSSD" = e."ID_RSSD"
    WHERE e."IS_ACTIVE" = TRUE
      AND a.total_assets > 10000000000           -- > $10B
)
SELECT
    bank_name,
    ROUND(uninsured_pct, 4) AS uninsured_assets_percentage
FROM combined
ORDER BY uninsured_assets_percentage DESC
LIMIT 10;