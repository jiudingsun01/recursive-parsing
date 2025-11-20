WITH a01b3_apps AS (   -- 1.  all applications that have at least one CPC code starting with 'A01B3'
    SELECT DISTINCT
           p."application_number"                       AS app_num,
           p."filing_date"                              AS filing_date,
           p."country_code"                             AS country_code,
           a.value:"name"::string                       AS assignee_name
    FROM PATENTS.PATENTS."PUBLICATIONS"  AS p
         ,LATERAL FLATTEN(input => p."cpc")             AS c          -- expand CPC codes
         ,LATERAL FLATTEN(input => p."assignee_harmonized") AS a      -- expand assignees
    WHERE c.value:"code"::string LIKE 'A01B3%'                         -- CPC class filter
      AND a.value:"name" IS NOT NULL
      AND p."filing_date" IS NOT NULL
),                                                               -- 2. total applications per assignee
assignee_totals AS (
    SELECT
        assignee_name,
        COUNT(DISTINCT app_num)       AS total_apps
    FROM a01b3_apps
    GROUP BY assignee_name
),                                                               -- 3. yearly counts per assignee
assignee_year_counts AS (
    SELECT
        assignee_name,
        FLOOR(filing_date/10000)      AS filing_year,
        COUNT(DISTINCT app_num)       AS apps_in_year
    FROM a01b3_apps
    GROUP BY assignee_name, FLOOR(filing_date/10000)
),                                                               -- 4. pick, for each assignee, the year with most apps
best_year_per_assignee AS (
    SELECT *
    FROM (
        SELECT
            assignee_name,
            filing_year,
            apps_in_year,
            ROW_NUMBER() OVER (PARTITION BY assignee_name
                               ORDER BY apps_in_year DESC, filing_year) AS rn
        FROM assignee_year_counts
    )
    WHERE rn = 1
),                                                               -- 5. country counts within each (assignee, best year)
assignee_year_country AS (
    SELECT
        a.assignee_name,
        FLOOR(a.filing_date/10000)    AS filing_year,
        a.country_code,
        COUNT(DISTINCT a.app_num)     AS apps_cnt
    FROM a01b3_apps a
    JOIN best_year_per_assignee b
      ON a.assignee_name = b.assignee_name
     AND FLOOR(a.filing_date/10000) = b.filing_year
    GROUP BY a.assignee_name, FLOOR(a.filing_date/10000), a.country_code
),                                                               -- 6. pick top country per (assignee, best year)
top_country_per_best_year AS (
    SELECT *
    FROM (
        SELECT
            assignee_name,
            filing_year,
            country_code,
            apps_cnt,
            ROW_NUMBER() OVER (PARTITION BY assignee_name, filing_year
                               ORDER BY apps_cnt DESC, country_code) AS rn
        FROM assignee_year_country
    )
    WHERE rn = 1
)                                                                -- 7. assemble final result and keep top 3 assignees
SELECT
    t.assignee_name                                          AS "ASSIGNEE_NAME",
    t.total_apps                                             AS "TOTAL_APPLICATIONS",
    b.filing_year                                            AS "TOP_YEAR",
    b.apps_in_year                                           AS "APPLICATIONS_IN_TOP_YEAR",
    c.country_code                                           AS "TOP_COUNTRY_CODE_IN_TOP_YEAR"
FROM assignee_totals              t
JOIN best_year_per_assignee       b ON t.assignee_name = b.assignee_name
JOIN top_country_per_best_year    c ON b.assignee_name = c.assignee_name
                                     AND b.filing_year    = c.filing_year
QUALIFY ROW_NUMBER() OVER (ORDER BY t.total_apps DESC) <= 3
ORDER BY t.total_apps DESC, t.assignee_name;