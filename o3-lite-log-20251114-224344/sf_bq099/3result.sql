WITH cpc_docs AS (   -- all publications that contain CPC symbols starting with A01B3
    SELECT
        p."application_number"            AS app_num,
        p."filing_date"                   AS filing_date,
        p."country_code"                  AS country_code,
        ah.value:"name"::STRING           AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS  p,
         LATERAL FLATTEN(input => p."cpc")                     c,
         LATERAL FLATTEN(input => p."assignee_harmonized")     ah
    WHERE c.value:"code"::STRING LIKE 'A01B3%'                      -- CPC class filter
      AND ah.value:"name" IS NOT NULL
      AND p."application_number" IS NOT NULL
      AND p."filing_date"        IS NOT NULL
),                                                            -- keep one record per (assignee, application)
apps AS (                 
    SELECT DISTINCT
           assignee_name,
           app_num,
           country_code,
           YEAR(TO_DATE(filing_date::STRING,'YYYYMMDD'))      AS filing_year
    FROM cpc_docs
),                                                            -- total applications per assignee
assignee_totals AS (
    SELECT assignee_name,
           COUNT(DISTINCT app_num)                            AS total_apps
    FROM apps
    GROUP BY assignee_name
),                                                            -- 3 largest assignees
top3 AS (
    SELECT *
    FROM assignee_totals
    ORDER BY total_apps DESC, assignee_name
    LIMIT 3
),                                                            -- applications per assignee per year
year_counts AS (
    SELECT a.assignee_name,
           a.filing_year,
           COUNT(DISTINCT a.app_num)                          AS apps_in_year
    FROM apps a
    JOIN top3 t
      ON a.assignee_name = t.assignee_name
    GROUP BY a.assignee_name, a.filing_year
),                                                            -- pick year with most applications for each assignee
best_year AS (
    SELECT  y.assignee_name,
            y.filing_year,
            y.apps_in_year,
            ROW_NUMBER() OVER (PARTITION BY y.assignee_name
                               ORDER BY y.apps_in_year DESC, y.filing_year) AS rn
    FROM year_counts y
),                                                            -- country with most filings in that best year
country_counts AS (
    SELECT a.assignee_name,
           a.filing_year,
           a.country_code,
           COUNT(DISTINCT a.app_num)                          AS apps_ctry_year
    FROM apps a
    JOIN best_year b
      ON a.assignee_name = b.assignee_name
     AND a.filing_year  = b.filing_year
    WHERE b.rn = 1
    GROUP BY a.assignee_name, a.filing_year, a.country_code
), 
best_country AS (
    SELECT  c.assignee_name,
            c.filing_year,
            c.country_code,
            ROW_NUMBER() OVER (PARTITION BY c.assignee_name
                               ORDER BY c.apps_ctry_year DESC, c.country_code) AS rn
    FROM country_counts c
)
SELECT  t.assignee_name                                            AS "ASSIGNEE",
        t.total_apps                                               AS "TOTAL_APPLICATIONS",
        b.filing_year                                              AS "TOP_YEAR",
        b.apps_in_year                                             AS "APPLICATIONS_IN_TOP_YEAR",
        bc.country_code                                            AS "TOP_COUNTRY_CODE_IN_TOP_YEAR"
FROM       top3              t
JOIN       best_year         b   ON t.assignee_name = b.assignee_name AND b.rn = 1
JOIN       best_country      bc  ON bc.assignee_name = t.assignee_name 
                                 AND bc.filing_year  = b.filing_year 
                                 AND bc.rn = 1
ORDER BY t.total_apps DESC, t.assignee_name;