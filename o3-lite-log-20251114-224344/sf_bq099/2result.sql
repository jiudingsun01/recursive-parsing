WITH filtered AS (
    /* Publications that have at least one CPC code starting with 'A01B3'                    */
    SELECT
        p."application_number"                               AS app_no,
        COALESCE(p."country_code", 'UNKNOWN')                AS country_code,
        TRY_TO_NUMBER(LEFT(p."filing_date"::STRING, 4))      AS filing_year,
        ah.value:"name"::STRING                              AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS               p
         ,LATERAL FLATTEN(input => p."cpc")         c
         ,LATERAL FLATTEN(input => p."assignee_harmonized") ah
    WHERE c.value:"code"::STRING LIKE 'A01B3%'          -- target CPC subclass
      AND ah.value:"name" IS NOT NULL
      AND p."filing_date" IS NOT NULL
),  

/***** 1. total applications per assignee, keep top-3 **************************************/
top_assignees AS (
    SELECT
        assignee_name,
        COUNT(DISTINCT app_no) AS total_apps
    FROM filtered
    GROUP BY assignee_name
    ORDER BY total_apps DESC
    LIMIT 3
),

/***** 2. applications per assignee per year ************************************************/
assignee_year_counts AS (
    SELECT
        f.assignee_name,
        f.filing_year,
        COUNT(DISTINCT f.app_no) AS apps_in_year
    FROM filtered f
    JOIN top_assignees t
      ON t.assignee_name = f.assignee_name
    GROUP BY f.assignee_name, f.filing_year
),

/***** 3. pick, for every assignee, the year with most applications *************************/
top_years AS (
    SELECT
        assignee_name,
        filing_year          AS top_year,
        apps_in_year,
        ROW_NUMBER() OVER (PARTITION BY assignee_name
                           ORDER BY apps_in_year DESC, filing_year) AS rn
    FROM assignee_year_counts
),
assignee_top_year AS (
    SELECT assignee_name, top_year, apps_in_year
    FROM top_years
    WHERE rn = 1
),

/***** 4. count applications by country in each assignee’s top year ************************/
country_counts AS (
    SELECT
        f.assignee_name,
        y.top_year,
        f.country_code,
        COUNT(DISTINCT f.app_no) AS apps_in_country
    FROM filtered f
    JOIN assignee_top_year y
      ON y.assignee_name = f.assignee_name
     AND f.filing_year   = y.top_year
    GROUP BY f.assignee_name, y.top_year, f.country_code
),
country_rank AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY assignee_name, top_year
                           ORDER BY apps_in_country DESC, country_code) AS rn
    FROM country_counts
),
top_country AS (
    SELECT
        assignee_name,
        top_year,
        country_code AS top_country_code
    FROM country_rank
    WHERE rn = 1
)

/***** 5. final result **********************************************************************/
SELECT
    t.assignee_name                                           AS "ASSIGNEE_NAME",
    t.total_apps                                              AS "TOTAL_NUMBER_OF_APPLICATIONS",
    y.top_year                                                AS "YEAR_WITH_MOST_APPLICATIONS",
    y.apps_in_year                                            AS "APPLICATIONS_IN_TOP_YEAR",
    c.top_country_code                                        AS "TOP_COUNTRY_CODE_IN_TOP_YEAR"
FROM top_assignees      t
JOIN assignee_top_year  y ON y.assignee_name = t.assignee_name
JOIN top_country        c ON c.assignee_name = t.assignee_name;