/* =====================================================================
   Highest exponential moving average (α = 0.1, r = 0.9) of yearly
   patent-filing counts for CPC level-4 technology areas, based on
   patents granted in Germany during December-2016.
   ===================================================================== */
WITH
/* 1.  Publications granted in Germany in December-2016 ----------------*/
target_pubs AS (
    SELECT  "publication_number",
            "filing_date",          -- YYYYMMDD  (NUMBER)
            "cpc"
    FROM    PATENTS.PATENTS.PUBLICATIONS
    WHERE   "country_code" = 'DE'
      AND   "grant_date"   BETWEEN 20161201 AND 20161231
      AND   "filing_date"  IS NOT NULL
      AND   "filing_date"  <> 0
),

/* 2.  Explode CPC codes (one row per CPC code) ------------------------*/
target_cpc AS (
    SELECT  tp."publication_number",
            tp."filing_date",
            f.value:"code"::STRING AS cpc_code
    FROM    target_pubs tp,
            LATERAL FLATTEN ( INPUT => tp."cpc" ) f
    WHERE   f.value:"code" IS NOT NULL
),

/* 3.  Keep CPC level-4 group  +  filing year --------------------------*/
filtered AS (
    SELECT
        SUBSTR( REGEXP_REPLACE(cpc_code,'[^A-Z0-9]',''), 1, 4 )  AS cpc_group,
        TO_NUMBER( SUBSTR( TO_VARCHAR("filing_date"), 1, 4 ) )   AS filing_year
    FROM   target_cpc
    WHERE  LENGTH( SUBSTR( REGEXP_REPLACE(cpc_code,'[^A-Z0-9]',''),1,4) ) = 4
),

/* 4.  Yearly filing counts per CPC group -----------------------------*/
yearly_counts AS (
    SELECT  cpc_group,
            filing_year                       AS year,
            COUNT(*)                          AS filings
    FROM    filtered
    GROUP BY cpc_group, filing_year
),

/* 5.  Compute EMA for each (cpc_group , year) ------------------------*/
ema_series AS (
    SELECT
        yc.cpc_group,
        yc.year,
        yc.filings,
        /* Row number starting at 0 (oldest year = 0) */
        ROW_NUMBER() OVER (PARTITION BY yc.cpc_group ORDER BY yc.year) - 1
            AS rn,
        /* First year's filing count for the group */
        FIRST_VALUE(yc.filings)
            OVER (PARTITION BY yc.cpc_group ORDER BY yc.year
                  ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)
            AS first_filings,
        /* Adjusted value for closed-form EMA computation */
        yc.filings / POWER(0.9 , ROW_NUMBER() OVER (PARTITION BY yc.cpc_group ORDER BY yc.year) - 1)
            AS adj_val
    FROM   yearly_counts yc
),
/* 6.  Add cumulative adjusted sum and final EMA ----------------------*/
ema_calc AS (
    SELECT
        es.cpc_group,
        es.year,
        es.filings,
        es.rn,
        /* cumulative sum of adjusted values up to current year */
        SUM(es.adj_val)
            OVER (PARTITION BY es.cpc_group ORDER BY es.year
                  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS cum_adj,
        es.first_filings
    FROM   ema_series es
),
final_ema AS (
    SELECT
        cpc_group,
        year,
        /* Closed-form EMA (α = 0.1, r = 0.9) ------------------------*/
        POWER(0.9 , rn) * ( first_filings + 0.1 * ( cum_adj - first_filings ) )
            AS ema
    FROM   ema_calc
),

/* 7.  Select the year with highest EMA per CPC group -----------------*/
best_years AS (
    SELECT
        cpc_group,
        year     AS best_year,
        ema,
        ROW_NUMBER() OVER (PARTITION BY cpc_group ORDER BY ema DESC) AS rnk
    FROM   final_ema
)

/* 8.  Final output with CPC definition title -------------------------*/
SELECT
       COALESCE(cd."titleFull", 'UNKNOWN')  AS "full_title",
       b.cpc_group                          AS "cpc_group",
       b.best_year                          AS "best_year"
FROM   best_years b
LEFT   JOIN PATENTS.PATENTS.CPC_DEFINITION cd
          ON cd."symbol" = b.cpc_group
WHERE  b.rnk = 1
ORDER  BY b.ema DESC;