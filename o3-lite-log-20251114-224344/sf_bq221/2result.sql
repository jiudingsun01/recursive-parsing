/*  Exponential-moving-average (α = 0.20) of patent-filing counts
    per CPC level-5 group ‑- return, for every group, the calendar
    year in which that EMA is highest, together with the CPC title  */

WITH

/* ------------------------------------------------------------
   1.  First CPC code for every publication that has
       (a) a filing date   and
       (b) a non-empty application number
------------------------------------------------------------ */
first_cpc AS (
    SELECT
        /* first (index = 0) CPC symbol stored in the VARIANT array */
        f.value:"code"::string                       AS full_cpc_code ,
        p."filing_date"                              AS filing_date
    FROM PATENTS.PATENTS.PUBLICATIONS  p
         ,LATERAL FLATTEN(INPUT => p."cpc") f
    WHERE f.index = 0
      AND p."application_number" IS NOT NULL
      AND TRIM(p."application_number") <> ''
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0                       -- YYYYMMDD numeric
),

/* ------------------------------------------------------------
   2.  CPC level-5 main-group symbol  +  filing year
------------------------------------------------------------ */
cpc_level5 AS (
    SELECT
        /* convert e.g.  H04L9/08  ->  H04L9/00                */
        CASE
            WHEN POSITION('/' IN full_cpc_code) > 0
            THEN REGEXP_REPLACE(full_cpc_code, '/.*$', '/00')
            ELSE full_cpc_code
        END                                           AS cpc_symbol ,
        FLOOR(filing_date / 10000)                    AS filing_year
    FROM first_cpc
),

/* ------------------------------------------------------------
   3.  Annual counts per CPC level-5 group
------------------------------------------------------------ */
yearly_counts AS (
    SELECT
        cpc_symbol ,
        filing_year ,
        COUNT(*)                         AS cnt
    FROM cpc_level5
    GROUP BY cpc_symbol, filing_year
),

/* ------------------------------------------------------------
   4.  Chronological ordering within each CPC group
------------------------------------------------------------ */
ordered_counts AS (
    SELECT
        cpc_symbol ,
        filing_year ,
        cnt ,
        ROW_NUMBER() OVER (PARTITION BY cpc_symbol
                           ORDER BY filing_year)      AS rn
    FROM yearly_counts
),

/* ------------------------------------------------------------
   5.  Recursive EMA calculation   (EMAₜ = α·xₜ + (1-α)·EMAₜ₋₁)
------------------------------------------------------------ */
ema_rec (cpc_symbol, filing_year, rn, ema) AS (

    /* base year (earliest year) -> EMA = first count              */
    SELECT
        cpc_symbol ,
        filing_year ,
        rn ,
        cnt::FLOAT                           AS ema
    FROM ordered_counts
    WHERE rn = 1

    UNION ALL

    /* subsequent years                                             */
    SELECT
        o.cpc_symbol ,
        o.filing_year ,
        o.rn ,
        0.20 * o.cnt + 0.80 * e.ema           AS ema
    FROM ema_rec        e
    JOIN ordered_counts o
      ON  o.cpc_symbol = e.cpc_symbol
     AND o.rn         = e.rn + 1
),

/* ------------------------------------------------------------
   6.  Select the year with the maximum EMA per CPC group
------------------------------------------------------------ */
best_year_per_group AS (
    SELECT
        cpc_symbol ,
        filing_year               AS best_year ,
        ema                       AS max_ema ,
        ROW_NUMBER() OVER (PARTITION BY cpc_symbol
                           ORDER BY ema DESC, filing_year ASC) AS rk
    FROM ema_rec
)

SELECT
    b.cpc_symbol                                  AS cpc_symbol_level5 ,
    d."titleFull"                                 AS cpc_title ,
    b.best_year ,
    ROUND(b.max_ema, 4)                           AS max_ema
FROM best_year_per_group  b
LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION d
       ON d."symbol" = b.cpc_symbol
      AND d."level"  = 5.0                        -- level stored as FLOAT
WHERE b.rk = 1
ORDER BY b.max_ema DESC;