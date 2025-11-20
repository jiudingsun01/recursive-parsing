-- Identify CPC technology areas (level-5) whose yearly patent-filing
-- Exponential Moving Average (α = 0.2) reaches the highest value,
-- and return that “best-year” together with the full CPC title
WITH
/* 1.  Publications that have a filing date and an application number,
       together with the FIRST CPC code                                                  */
filtered_pubs AS (
    SELECT
        "publication_number",
        "family_id",
        "filing_date",
        TO_NUMBER("filing_date")                            AS filing_date_num,
        "application_number",
        /* first CPC code (if present) */
        IFF("cpc" IS NULL OR ARRAY_SIZE("cpc") = 0,
            NULL,
            ("cpc")[0]:code::string)                       AS cpc_full
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "filing_date" IS NOT NULL
      AND "filing_date" > 0
      AND "application_number" IS NOT NULL
      AND TRIM("application_number") <> ''
),
/* 2.  Keep only rows having a CPC code and derive
       – the calendar year
       – the CPC level-5 group (first 5 characters before “/”)                             */
cpc_grouped AS (
    SELECT
        UPPER(SUBSTR(REGEXP_REPLACE(cpc_full, '/.*$', ''), 1, 5))   AS cpc_group,
        TO_NUMBER(LEFT(filing_date_num::VARCHAR, 4))                AS year
    FROM filtered_pubs
    WHERE cpc_full IS NOT NULL
),
/* 3.  Yearly patent-filing counts per CPC level-5 group                                   */
counts AS (
    SELECT
        cpc_group,
        year,
        COUNT(*)                                                   AS filings
    FROM cpc_grouped
    GROUP BY cpc_group, year
),
/* 4.  Ensure chronological ordering inside each CPC group                                */
ordered AS (
    SELECT
        cpc_group,
        year,
        filings,
        ROW_NUMBER() OVER (PARTITION BY cpc_group ORDER BY year)   AS rn
    FROM counts
),
/* 5.  Recursive EMA calculation:  EMAₜ = 0.2·xₜ + 0.8·EMAₜ₋₁                                 */
EMA_RECURSIVE (cpc_group, year, filings, ema, rn) AS (
    -- Anchor (first year for every CPC group)
    SELECT
        cpc_group,
        year,
        filings,
        CAST(filings AS FLOAT)                                     AS ema,
        rn
    FROM ordered
    WHERE rn = 1

    UNION ALL

    -- Recursive step
    SELECT
        o.cpc_group,
        o.year,
        o.filings,
        0.2 * o.filings + 0.8 * e.ema                             AS ema,
        o.rn
    FROM EMA_RECURSIVE e
    JOIN ordered       o
      ON o.cpc_group = e.cpc_group
     AND o.rn        = e.rn + 1
),
/* 6.  For every CPC group, keep the year whose EMA is maximal (“best year”)               */
best_years AS (
    SELECT
        cpc_group,
        year                AS best_year,
        ema                 AS max_ema,
        ROW_NUMBER() OVER (PARTITION BY cpc_group ORDER BY ema DESC, year) AS rnk
    FROM EMA_RECURSIVE
),
best_per_group AS (
    SELECT
        cpc_group,
        best_year,
        max_ema
    FROM best_years
    WHERE rnk = 1
),
/* 7.  Attach a human-readable CPC title.
       The CPC_DEFINITION table may not have an entry exactly equal to “H04L9”,
       therefore take the shortest symbol that BEGINS with the level-5 code.              */
title_lookup AS (
    SELECT
        bp.cpc_group,
        cd."titleFull",
        ROW_NUMBER() OVER (PARTITION BY bp.cpc_group ORDER BY LENGTH(cd."symbol")) AS rnk
    FROM best_per_group bp
    JOIN PATENTS.PATENTS.CPC_DEFINITION cd
      ON cd."symbol" LIKE bp.cpc_group || '%'
),
titles AS (
    SELECT
        cpc_group,
        "titleFull"
    FROM title_lookup
    WHERE rnk = 1
)
/* 8.  Final result                                                                        */
SELECT
    bp.cpc_group                              AS "CPC_GROUP_LEVEL_5",
    COALESCE(t."titleFull", bp.cpc_group)     AS "CPC_TITLE",
    bp.best_year                              AS "BEST_YEAR",
    ROUND(bp.max_ema, 4)                      AS "HIGHEST_EMA"
FROM best_per_group  bp
LEFT JOIN titles     t
       ON bp.cpc_group = t.cpc_group
ORDER BY bp.cpc_group;