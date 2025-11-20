/* ---------------------------------------------------------------
   Highest EMA (α = 0.1) of German patent filings (granted Dec-2016)
   per CPC technology area (level-4)
------------------------------------------------------------------*/
WITH RECURSIVE
/* 1. German patents granted in December-2016 --------------------*/
filtered_pubs AS (
    SELECT  p."publication_number",
            p."filing_date",
            p."cpc"
    FROM    PATENTS.PATENTS.PUBLICATIONS p
    WHERE   p."country_code" = 'DE'
      AND   p."grant_date"   BETWEEN 20161201 AND 20161231
      AND   p."filing_date" IS NOT NULL
      AND   p."cpc"        IS NOT NULL
),

/* 2. Explode CPC list and keep 4-character group ---------------*/
cpc_expanded AS (
    SELECT  DISTINCT
            f."publication_number",
            f."filing_date",
            UPPER(SUBSTR(c.value:"code"::string, 1, 4)) AS cpc_group4
    FROM    filtered_pubs f,
            LATERAL FLATTEN(input => f."cpc") c
),

/* 3. Count filings per year per CPC group ----------------------*/
yearly_filings AS (
    SELECT  cpc_group4,
            CAST(FLOOR("filing_date" / 10000) AS INT) AS filing_year,
            COUNT(DISTINCT "publication_number")      AS filings
    FROM    cpc_expanded
    GROUP BY cpc_group4, filing_year
),

/* 4. Add row number per group for recursive ordering -----------*/
ordered_years AS (
    SELECT  cpc_group4,
            filing_year,
            filings,
            ROW_NUMBER() OVER (PARTITION BY cpc_group4 ORDER BY filing_year) AS rn
    FROM    yearly_filings
),

/* 5. Recursive EMA calculation (α = 0.1) -----------------------*/
ema (cpc_group4, filing_year, filings, ema_value, rn) AS (
    /* Anchor: first year of each group */
    SELECT  cpc_group4,
            filing_year,
            filings,
            CAST(filings AS FLOAT) AS ema_value,
            rn
    FROM    ordered_years
    WHERE   rn = 1

    UNION ALL

    /* Recursion: subsequent years */
    SELECT  o.cpc_group4,
            o.filing_year,
            o.filings,
            0.1 * o.filings + 0.9 * e.ema_value AS ema_value,
            o.rn
    FROM    ordered_years o
    JOIN    ema            e
      ON    o.cpc_group4 = e.cpc_group4
     AND    o.rn         = e.rn + 1
),

/* 6. Select year with highest EMA per CPC group ----------------*/
peak_years AS (
    SELECT  cpc_group4,
            filing_year      AS best_year,
            ema_value,
            ROW_NUMBER() OVER (PARTITION BY cpc_group4 ORDER BY ema_value DESC) AS rk
    FROM    ema
    QUALIFY rk = 1
)

/* 7. Final output ----------------------------------------------*/
SELECT  COALESCE(cd."titleFull", '') AS "CPC_TITLE",
        p.cpc_group4                 AS "CPC_GROUP",
        p.best_year                  AS "BEST_YEAR"
FROM    peak_years p
LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION cd
       ON cd."symbol" = p.cpc_group4
ORDER BY p.ema_value DESC;