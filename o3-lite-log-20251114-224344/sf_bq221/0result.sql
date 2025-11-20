/*  Identify, for every CPC level-5 group, the year with the highest
    Exponential Moving Average (α = 0.20) of patent filings.               */
WITH RECURSIVE
/* 1. Keep publications that have an application number, a valid filing
      date (> 0), and at least one CPC entry – keep only the FIRST CPC.    */
first_cpc AS (
    SELECT
        "publication_number",
        "filing_date",
        /* first CPC code in the JSON array */
        "cpc"[0]:code::string         AS full_cpc_code
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "application_number" IS NOT NULL
      AND "application_number" <> ''
      AND "filing_date" IS NOT NULL
      AND "filing_date" > 0
      AND "cpc" IS NOT NULL
),
/* 2. Reduce the CPC to level-5 (main group + “/00”) and extract filing year */
codes_level5 AS (
    SELECT
        /* main group: section-class-subclass-main-group + '/00' */
        REGEXP_REPLACE(full_cpc_code,
                       '^([A-HY][0-9]{2}[A-Z][0-9]+).*',
                       '\\1/00')                AS cpc_lvl5,
        TO_NUMBER(SUBSTR(TO_VARCHAR("filing_date"), 1, 4))  AS filing_year,
        "publication_number"
    FROM first_cpc
    WHERE full_cpc_code IS NOT NULL
),
/* 3. Yearly distinct-publication count per CPC level-5 group              */
yearly_counts AS (
    SELECT
        cpc_lvl5,
        filing_year,
        COUNT(DISTINCT "publication_number") AS filings
    FROM codes_level5
    WHERE cpc_lvl5 IS NOT NULL
    GROUP BY cpc_lvl5, filing_year
),
/* 4. Order the yearly rows for recursive EMA calculation                   */
ordered_counts AS (
    SELECT
        cpc_lvl5,
        filing_year,
        filings,
        ROW_NUMBER() OVER (PARTITION BY cpc_lvl5 ORDER BY filing_year) AS rn
    FROM yearly_counts
),
/* 5. Recursive EMA:  EMA_t = 0.20*x_t + 0.80*EMA_{t-1}                    */
ema_calc AS (
      /* base case: first year per CPC group                                */
      SELECT
          cpc_lvl5,
          filing_year,
          rn,
          filings,
          CAST(filings AS FLOAT)                 AS ema
      FROM ordered_counts
      WHERE rn = 1

      UNION ALL

      /* recursive step                                                     */
      SELECT
          o.cpc_lvl5,
          o.filing_year,
          o.rn,
          o.filings,
          0.20 * o.filings + 0.80 * e.ema        AS ema
      FROM ordered_counts o
      JOIN ema_calc      e
        ON o.cpc_lvl5 = e.cpc_lvl5
       AND o.rn       = e.rn + 1
),
/* 6. Pick, for each CPC group, the year with the highest EMA              */
best_years AS (
    SELECT
        cpc_lvl5,
        filing_year   AS best_year,
        ema           AS max_ema
    FROM (
        SELECT
            cpc_lvl5,
            filing_year,
            ema,
            ROW_NUMBER() OVER (PARTITION BY cpc_lvl5
                               ORDER BY ema DESC, filing_year) AS ord
        FROM ema_calc
    )
    WHERE ord = 1
),
/* 7. Fetch CPC titles (level = 5)                                          */
titles AS (
    SELECT
        "symbol"     AS cpc_symbol,
        "titleFull"  AS cpc_title
    FROM PATENTS.PATENTS.CPC_DEFINITION
    WHERE "level" = 5
)
/* 8. Final output                                                          */
SELECT
    b.cpc_lvl5          AS "CPC_GROUP_LEVEL5",
    t.cpc_title         AS "CPC_TITLE",
    b.best_year         AS "BEST_YEAR",
    ROUND(b.max_ema,4)  AS "MAX_EXP_MOVING_AVG"
FROM best_years b
LEFT JOIN titles t
       ON t.cpc_symbol = b.cpc_lvl5
ORDER BY b.max_ema DESC;