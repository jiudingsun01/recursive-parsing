WITH cpc_pubs AS (
    /* All applications whose CPC codes begin with 'A61' and have an identified assignee */
    SELECT
        p."application_number"           AS app_num,
        p."filing_date"                  AS filing_date,
        LOWER(ah.value:"name"::string)   AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."cpc") c,
         LATERAL FLATTEN(input => p."assignee_harmonized") ah
    WHERE c.value:"code"::string LIKE 'A61%'          -- patent category A61
      AND p."application_number" IS NOT NULL
      AND p."filing_date" IS NOT NULL
), top_assignee AS (
    /* Identify the assignee with the highest number of A61 applications */
    SELECT assignee_name
    FROM (
        SELECT
            assignee_name,
            COUNT(DISTINCT app_num) AS app_cnt,
            ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT app_num) DESC) AS rn
        FROM cpc_pubs
        GROUP BY assignee_name
    )
    WHERE rn = 1                        -- keep only the top assignee
), yearly_counts AS (
    /* Count that assignee's applications per filing year */
    SELECT
        CAST(LEFT(filing_date::STRING, 4) AS INT) AS filing_year,
        COUNT(DISTINCT app_num)          AS apps_in_year
    FROM cpc_pubs cp
    JOIN top_assignee ta
      ON cp.assignee_name = ta.assignee_name
    GROUP BY filing_year
)
/* Return the year in which that assignee filed the most A61 applications */
SELECT filing_year AS "YEAR_WITH_MOST_APPLICATIONS"
FROM yearly_counts
ORDER BY apps_in_year DESC, filing_year
LIMIT 1;