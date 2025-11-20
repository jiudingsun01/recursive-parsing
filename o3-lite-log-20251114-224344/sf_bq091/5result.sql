WITH a61_pubs AS (      -- all publications that have at least one CPC code starting with 'A61'
    SELECT DISTINCT
        p."publication_number",
        p."filing_date",
        a.value:"name"::string              AS assignee_name
    FROM PATENTS.PATENTS."PUBLICATIONS" p
         ,LATERAL FLATTEN(input => p."cpc")        c
         ,LATERAL FLATTEN(input => p."assignee_harmonized") a
    WHERE UPPER(c.value:"code"::string) LIKE 'A61%'      -- keep only A61 CPC codes
      AND p."filing_date" IS NOT NULL
      AND a.value:"name" IS NOT NULL
),                                                       -- count applications per assignee
assignee_totals AS (
    SELECT
        assignee_name,
        COUNT(DISTINCT "publication_number") AS app_cnt
    FROM a61_pubs
    GROUP BY assignee_name
),                                                       -- pick the assignee with most applications
top_assignee AS (
    SELECT assignee_name
    FROM assignee_totals
    QUALIFY ROW_NUMBER() OVER (ORDER BY app_cnt DESC, assignee_name) = 1
),                                                       -- for that assignee, count filings per year
year_totals AS (
    SELECT
        FLOOR("filing_date"/10000)            AS filing_year,
        COUNT(DISTINCT "publication_number")  AS app_cnt
    FROM a61_pubs p
    JOIN top_assignee t
      ON p.assignee_name = t.assignee_name
    GROUP BY filing_year
)
SELECT filing_year
FROM year_totals
ORDER BY app_cnt DESC, filing_year
LIMIT 1;