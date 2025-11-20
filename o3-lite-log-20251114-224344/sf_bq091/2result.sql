WITH cpc_pub AS (   -- all publications that contain at least one CPC code starting with 'A61'
    SELECT DISTINCT
           COALESCE(p."application_number", p."application_number_formatted", p."publication_number") AS app_id,
           p."filing_date",
           p."assignee_harmonized"
    FROM PATENTS.PATENTS.PUBLICATIONS p
         , LATERAL FLATTEN(input => p."cpc") c
    WHERE c.value:"code"::string LIKE 'A61%'
),
assignee_expanded AS (   -- explode assignee list
    SELECT
        cp.app_id,
        cp."filing_date",
        ah.value:"name"::string AS assignee_name
    FROM cpc_pub cp
         , LATERAL FLATTEN(input => cp."assignee_harmonized") ah
    WHERE ah.value:"name" IS NOT NULL
),
top_assignee AS (   -- assignee with the largest number of A61 applications
    SELECT
        assignee_name,
        COUNT(DISTINCT app_id) AS total_apps
    FROM assignee_expanded
    GROUP BY assignee_name
    ORDER BY total_apps DESC
    LIMIT 1
),
apps_per_year AS (   -- yearly application counts for that assignee
    SELECT
        FLOOR(a."filing_date" / 10000) AS filing_year,
        COUNT(DISTINCT a.app_id)       AS apps_in_year
    FROM assignee_expanded a
    JOIN top_assignee t
      ON a.assignee_name = t.assignee_name
    WHERE a."filing_date" IS NOT NULL
    GROUP BY filing_year
)
-- year with the highest count
SELECT filing_year
FROM apps_per_year
ORDER BY apps_in_year DESC, filing_year
LIMIT 1;