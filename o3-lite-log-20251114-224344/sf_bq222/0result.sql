/* ===========================================================================================
   Highest exponential moving average (α = 0.1) of patent-filing counts per CPC-4 group
   for German patents.  The set of CPC groups is limited to those found in patents that
   were granted in Germany during December-2016.   (Snowflake SQL)
   =========================================================================================== */
WITH
/* ------------------------------------------------------------------
   1)  CPC-4 groups that appear in German patents granted in Dec-2016
   ------------------------------------------------------------------ */
dec2016_groups AS (
    SELECT DISTINCT
           SUBSTR(c.value:"code"::string, 1, 4)                       AS group_code
    FROM   PATENTS.PATENTS.PUBLICATIONS  p,
           LATERAL FLATTEN(input => p."cpc") c
    WHERE  p."country_code" = 'DE'
      AND  p."grant_date"  BETWEEN 20161201 AND 20161231
),

/* ------------------------------------------------------------------
   2)  All German filings (reasonable time window 1970-2016) that
       belong to the above CPC groups
   ------------------------------------------------------------------ */
all_filings AS (
    SELECT
        SUBSTR(c.value:"code"::string, 1, 4)                          AS group_code,
        (p."filing_date" / 10000)::INT                                AS year          -- YYYY
    FROM   PATENTS.PATENTS.PUBLICATIONS p,
           LATERAL FLATTEN(input => p."cpc") c
    WHERE  p."country_code" = 'DE'
      AND  p."filing_date" BETWEEN 19700101 AND 20161231
      AND  SUBSTR(c.value:"code"::string, 1, 4) IN (SELECT group_code FROM dec2016_groups)
),

/* ------------------------------------------------------------------
   3)  Annual filing counts per CPC-4 group
   ------------------------------------------------------------------ */
annual_counts AS (
    SELECT
        group_code,
        year,
        COUNT(*)                                         AS cnt
    FROM   all_filings
    GROUP  BY group_code, year
),

/* ------------------------------------------------------------------
   4)  Assign sequential row numbers per group to support recursion
   ------------------------------------------------------------------ */
ordered_counts AS (
    SELECT
        group_code,
        year,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY group_code ORDER BY year)     AS rn
    FROM   annual_counts
),

/* ------------------------------------------------------------------
   5)  Recursive EMA calculation:  EMA_t = 0.1*cnt_t + 0.9*EMA_(t-1)
   ------------------------------------------------------------------ */
ema_series (group_code, year, cnt, ema, rn) AS (
      /* seed */
      SELECT group_code, year, cnt, cnt AS ema, rn
      FROM   ordered_counts
      WHERE  rn = 1
      UNION ALL
      /* recursive step */
      SELECT
             oc.group_code,
             oc.year,
             oc.cnt,
             0.1 * oc.cnt + 0.9 * es.ema         AS ema,
             oc.rn
      FROM   ema_series  es
      JOIN   ordered_counts oc
             ON oc.group_code = es.group_code
            AND oc.rn        = es.rn + 1
),

/* ------------------------------------------------------------------
   6)  For each group, keep the year with the highest EMA
   ------------------------------------------------------------------ */
best_year AS (
    SELECT
        group_code,
        year              AS best_year,
        ema,
        ROW_NUMBER() OVER (PARTITION BY group_code ORDER BY ema DESC) AS pos
    FROM   ema_series
)

SELECT
       COALESCE(cd."titleFull", 'Title not available')    AS "title_full",
       b.group_code                                       AS "cpc_group",
       b.best_year                                        AS "year_with_highest_ema"
FROM   best_year  b
LEFT  JOIN PATENTS.PATENTS.CPC_DEFINITION cd
       ON  cd."symbol" = b.group_code
WHERE  b.pos = 1
ORDER  BY b.group_code;