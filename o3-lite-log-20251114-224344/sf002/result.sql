/*======================================================================
   Top-10 active U.S. banks (assets > $10 B) as of 2022-12-31
   ranked by highest percentage of uninsured assets
  ======================================================================*/

/* --- 1.  Identify the exact variable codes we need ------------------ */
WITH insured_var AS (          -- “% Insured (Estimated)”, reported in percent
    SELECT MIN("VARIABLE") AS var_code                      -- expect single code
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE LOWER("VARIABLE_NAME") LIKE '%insured (estimated)%'
      AND LOWER("UNIT")          LIKE '%percent%'
),               
asset_var AS (            -- Total assets, reported in USD  (FDIC code “ASSET”)
    SELECT MIN("VARIABLE") AS var_code
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ATTRIBUTES
    WHERE (LOWER("VARIABLE_NAME") LIKE '%total assets%' OR "VARIABLE" = 'ASSET')
      AND LOWER("UNIT") = 'usd'
),

/* --- 2.  Pull 31-Dec-2022 values from timeseries for those variables */
timeseries_filtered AS (
    SELECT
        "ID_RSSD",
        "VARIABLE",
        "VALUE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_TIMESERIES
    WHERE "DATE" = '2022-12-31'
      AND "VARIABLE" IN (
            (SELECT var_code FROM insured_var),
            (SELECT var_code FROM asset_var)
          )
),

/* --- 3.  Pivot the two variables into columns ---------------------- */
pivoted AS (
    SELECT
        "ID_RSSD",
        MAX(CASE WHEN "VARIABLE" = (SELECT var_code FROM insured_var)
                 THEN "VALUE" END)        AS insured_raw,
        MAX(CASE WHEN "VARIABLE" = (SELECT var_code FROM asset_var)
                 THEN "VALUE" END)        AS assets_usd
    FROM timeseries_filtered
    GROUP BY "ID_RSSD"
),

/* --- 4.  Join to bank entities & compute uninsured share ----------- */
bank_metrics AS (
    SELECT
        e."NAME"                                               AS bank_name,
        p.assets_usd,
        /* convert insured % from 0-100 to 0-1 if necessary */
        CASE
            WHEN p.insured_raw > 1 THEN p.insured_raw / 100
            ELSE p.insured_raw
        END                                                    AS insured_ratio
    FROM pivoted           p
    JOIN FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_INSTITUTION_ENTITIES e
          ON e."ID_RSSD" = p."ID_RSSD"
    WHERE e."CATEGORY"   = 'Bank'
      AND e."IS_ACTIVE"  = TRUE
      AND p.assets_usd   IS NOT NULL
      AND p.insured_raw  IS NOT NULL
),

/* --- 5.  Keep banks > $10 B & compute % uninsured ------------------ */
eligible AS (
    SELECT
        bank_name,
        1 - insured_ratio        AS uninsured_ratio
    FROM bank_metrics
    WHERE assets_usd > 10000000000        -- > $10 B
)

/* --- 6.  Final answer ---------------------------------------------- */
SELECT
    bank_name                               AS "BANK_NAME",
    ROUND(uninsured_ratio * 100, 4)         AS "UNINSURED_ASSETS_PERCENT"
FROM eligible
ORDER BY uninsured_ratio DESC
LIMIT 10;