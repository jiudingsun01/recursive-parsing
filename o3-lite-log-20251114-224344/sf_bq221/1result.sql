WITH RECURSIVE

/* 1. Keep only publications with a filing date and application number,
      and take their first CPC code                                            */
first_cpc AS (
    SELECT
        p."publication_number",
        p."application_number"                   AS application_number,
        p."filing_date"                          AS filing_date,
        f.value:"code"::STRING                   AS cpc_code
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN (INPUT => p."cpc") f
    WHERE f.index = 0
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0
      AND COALESCE(p."application_number", '') <> ''
      AND p."cpc" IS NOT NULL
),

/* 2. Convert the CPC code to level-5 group (e.g. H04L9/00) and derive year   */
grp_year AS (
    SELECT
        CASE
            WHEN POSITION('/' IN cpc_code) > 0
                 THEN CONCAT(SUBSTR(cpc_code, 1, POSITION('/' IN cpc_code) - 1), '/00')
            ELSE CONCAT(cpc_code, '/00')
        END                                   AS cpc_grp,
        application_number,
        FLOOR(filing_date / 10000)            AS filing_year
    FROM first_cpc
),

/* 3. Count distinct applications per CPC group and year                      */
year_counts AS (
    SELECT
        cpc_grp,
        filing_year,
        COUNT(DISTINCT application_number)    AS filings
    FROM grp_year
    GROUP BY cpc_grp, filing_year
),

/* 4. Assign sequential row numbers per CPC group                              */
ranked_years AS (
    SELECT
        cpc_grp,
        filing_year,
        filings,
        ROW_NUMBER() OVER (PARTITION BY cpc_grp ORDER BY filing_year) AS rn
    FROM year_counts
),

/* 5. Recursively compute EMA with α = 0.2                                     */
ema_calc AS (
    -- base year
    SELECT
        cpc_grp,
        filing_year,
        filings::FLOAT                       AS ema,
        rn
    FROM ranked_years
    WHERE rn = 1

    UNION ALL

    -- recursive step
    SELECT
        r.cpc_grp,
        r.filing_year,
        0.2 * r.filings + 0.8 * e.ema        AS ema,
        r.rn
    FROM ranked_years r
    JOIN ema_calc  e
      ON r.cpc_grp = e.cpc_grp
     AND r.rn      = e.rn + 1
),

/* 6. Select the year with the maximum EMA for each CPC group                  */
best_year_per_grp AS (
    SELECT
        cpc_grp,
        filing_year         AS best_year,
        ema,
        ROW_NUMBER() OVER (PARTITION BY cpc_grp ORDER BY ema DESC, filing_year) AS ord
    FROM ema_calc
),
best_grp AS (
    SELECT cpc_grp, best_year, ema
    FROM   best_year_per_grp
    WHERE  ord = 1
),

/* 7. Attach the full CPC title at level 5                                     */
titles AS (
    SELECT
        b.cpc_grp,
        b.best_year,
        b.ema,
        d."titleFull"                         AS cpc_title
    FROM best_grp b
    LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION d
           ON d."symbol" = b.cpc_grp
          AND d."level"  = 5
)

SELECT
    cpc_grp        AS "CPC_GROUP",
    cpc_title      AS "CPC_TITLE",
    best_year      AS "BEST_YEAR",
    ROUND(ema, 4)  AS "HIGHEST_EMA"
FROM titles
ORDER BY "HIGHEST_EMA" DESC,
         "CPC_GROUP";