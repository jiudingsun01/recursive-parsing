WITH RECURSIVE
/*--------------------------------------------------------------------
  1. Extract publications that have
       • non-empty application number
       • valid (non-zero) filing date
       • at least one CPC code
     Keep only the first CPC code and derive the filing year.
--------------------------------------------------------------------*/
base AS (
    SELECT
        p."publication_number",
        p."filing_date",
        FLOOR(p."filing_date" / 10000)                        AS filing_year,
        f.value:"code"::string                                AS first_cpc
    FROM PATENTS.PATENTS.PUBLICATIONS p
         , LATERAL FLATTEN(input => p."cpc") f
    WHERE f.index = 0                                   -- first CPC only
      AND p."application_number" IS NOT NULL
      AND p."application_number" <> ''
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0
),

/*--------------------------------------------------------------------
  2. Reduce CPC symbol to level-5 main group: e.g. H04L9/0844 -> H04L9/00
     Count yearly filings per CPC main group.
--------------------------------------------------------------------*/
yearly_counts AS (
    SELECT
        CONCAT(SPLIT_PART(first_cpc,'/',1), '/00')       AS group_code,
        filing_year                                      AS yr,
        COUNT(DISTINCT "publication_number")             AS filings
    FROM base
    WHERE first_cpc IS NOT NULL
      AND filing_year IS NOT NULL
    GROUP BY group_code, filing_year
),

/*--------------------------------------------------------------------
  3. Order observations per CPC group.
--------------------------------------------------------------------*/
ordered AS (
    SELECT
        group_code,
        yr,
        filings,
        ROW_NUMBER() OVER (PARTITION BY group_code ORDER BY yr) AS rn
    FROM yearly_counts
),

/*--------------------------------------------------------------------
  4. Recursively compute the Exponential Moving Average (α = 0.2)
       EMA_t = 0.2 * x_t + 0.8 * EMA_{t-1}
--------------------------------------------------------------------*/
ema_cte AS (
        /* Anchor row: first year for each group */
        SELECT
            group_code,
            yr,
            filings,
            filings::FLOAT                                  AS ema,
            rn
        FROM ordered
        WHERE rn = 1

        UNION ALL

        /* Recursive step */
        SELECT
            o.group_code,
            o.yr,
            o.filings,
            0.2 * o.filings + 0.8 * e.ema                   AS ema,
            o.rn
        FROM ema_cte e
        JOIN ordered o
          ON  o.group_code = e.group_code
         AND o.rn        = e.rn + 1
),

/*--------------------------------------------------------------------
  5. Identify the year with the highest EMA for each CPC group.
--------------------------------------------------------------------*/
ranked AS (
    SELECT
        group_code,
        yr          AS best_year,
        ema,
        ROW_NUMBER() OVER (PARTITION BY group_code ORDER BY ema DESC, yr) AS rnk
    FROM ema_cte
),
best AS (
    SELECT
        group_code,
        best_year,
        ema AS max_ema
    FROM ranked
    WHERE rnk = 1
),

/*--------------------------------------------------------------------
  6. Attach full CPC titles.
--------------------------------------------------------------------*/
final AS (
    SELECT
        b.group_code,
        COALESCE(d."titleFull", b.group_code)          AS cpc_title,
        b.best_year,
        ROUND(b.max_ema, 4)                            AS max_ema
    FROM best b
    LEFT JOIN PATENTS.PATENTS.CPC_DEFINITION d
           ON d."symbol" = b.group_code
)

SELECT
    cpc_title,
    group_code  AS cpc_group,
    best_year,
    max_ema
FROM final
ORDER BY max_ema DESC;