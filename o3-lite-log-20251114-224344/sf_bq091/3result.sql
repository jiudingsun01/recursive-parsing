WITH flat AS (   -- explode CPC and assignee arrays and keep only A61 records
    SELECT
        p."application_number"                       AS application_number,
        p."filing_date"                              AS filing_date,
        ah.value:"name"::STRING                      AS assignee_name,
        c.value:"code"::STRING                       AS cpc_code
    FROM PATENTS.PATENTS.PUBLICATIONS p
         , LATERAL FLATTEN(input => p."cpc")                c
         , LATERAL FLATTEN(input => p."assignee_harmonized") ah
    WHERE c.value:"code"::STRING ILIKE 'A61%'               -- CPC section A61
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0
      AND p."application_number" IS NOT NULL
      AND ah.value:"name" IS NOT NULL
),
assignee_apps AS (   -- one row per (application, assignee)
    SELECT DISTINCT
        application_number,
        filing_date,
        assignee_name
    FROM flat
),
assignee_totals AS (  -- total A61 applications per assignee
    SELECT
        assignee_name,
        COUNT(*) AS total_apps
    FROM assignee_apps
    GROUP BY assignee_name
),
ranked_assignees AS ( -- rank assignees by total apps
    SELECT
        assignee_name,
        total_apps,
        ROW_NUMBER() OVER (ORDER BY total_apps DESC) AS rn
    FROM assignee_totals
),
top_assignee_yearly AS ( -- yearly counts for the top assignee
    SELECT
        FLOOR(filing_date / 10000)        AS filing_year,   -- extract YYYY
        COUNT(*)                          AS num_apps
    FROM assignee_apps a
    JOIN ranked_assignees r
      ON a.assignee_name = r.assignee_name
    WHERE r.rn = 1                         -- keep only the top assignee
    GROUP BY filing_year
)
-- year in which the top assignee filed the most A61 applications
SELECT filing_year
FROM top_assignee_yearly
ORDER BY num_apps DESC, filing_year
LIMIT 1;