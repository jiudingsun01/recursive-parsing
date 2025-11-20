WITH A61_APPS AS (
    -- all publications whose CPC code starts with 'A61', with each assignee name unfolded
    SELECT
        p."application_number",
        p."filing_date",
        ah.value:"name"::string AS assignee_name
    FROM "PATENTS"."PATENTS"."PUBLICATIONS" AS p
         , LATERAL FLATTEN(input => p."cpc")  AS cpcf
         , LATERAL FLATTEN(input => p."assignee_harmonized") AS ah
    WHERE cpcf.value:"code"::string ILIKE 'A61%'           -- CPC category A61…
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" <> 0
),
-- identify the assignee with the highest number of A61 applications
TOP_ASSIGNEE AS (
    SELECT
        assignee_name,
        COUNT(DISTINCT "application_number") AS total_apps
    FROM A61_APPS
    GROUP BY assignee_name
    ORDER BY total_apps DESC
    LIMIT 1
),
-- keep only publications belonging to that top assignee
TOP_ASSIGNEE_APPS AS (
    SELECT a.*
    FROM A61_APPS AS a
    JOIN TOP_ASSIGNEE AS t
      ON a.assignee_name = t.assignee_name
)
-- determine the year in which this assignee filed the most A61 applications
SELECT
    EXTRACT(year FROM TO_DATE(TO_CHAR("filing_date"), 'YYYYMMDD')) AS filing_year,
    COUNT(DISTINCT "application_number") AS applications_in_year
FROM TOP_ASSIGNEE_APPS
GROUP BY filing_year
ORDER BY applications_in_year DESC
LIMIT 1;