/*  Year in which the assignee having the most A61-category applications
    filed the largest number of such applications.                       */

WITH a61_pubs AS (      /* 1) keep only A61 publications, avoid FLATTEN for speed */
    SELECT
        p."application_number_formatted"                          AS app_num,
        TO_NUMBER(SUBSTR(TO_VARCHAR(p."filing_date"), 1, 4))      AS year,
        LOWER(TRIM(p."assignee_harmonized"[0]:"name"::STRING))    AS assignee
    FROM PATENTS.PATENTS.PUBLICATIONS AS p
    WHERE p."application_number_formatted" IS NOT NULL
      AND p."filing_date"              IS NOT NULL
      AND p."assignee_harmonized"[0]:"name" IS NOT NULL
      /* the CPC array (stored as VARIANT) contains at least one code starting with A61 */
      AND p."cpc" IS NOT NULL
      AND p."cpc"::STRING LIKE '%"code":"A61%'     -- fast string search, no FLATTEN
), 

top_assignee AS (       /* 2) find assignee with most A61 applications */
    SELECT assignee
    FROM (
        SELECT
            assignee,
            COUNT(DISTINCT app_num) AS total_apps,
            ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT app_num) DESC) AS rn
        FROM a61_pubs
        GROUP BY assignee
    )
    WHERE rn = 1
),

yearly_totals AS (      /* 3) count that assignee's filings per year */
    SELECT
        year,
        COUNT(DISTINCT app_num) AS apps_in_year
    FROM a61_pubs
    WHERE assignee = (SELECT assignee FROM top_assignee)
    GROUP BY year
)

-- 4) return the peak year
SELECT year AS year_with_most_applications
FROM (
    SELECT
        year,
        apps_in_year,
        ROW_NUMBER() OVER (ORDER BY apps_in_year DESC, year) AS rn
    FROM yearly_totals
)
WHERE rn = 1;