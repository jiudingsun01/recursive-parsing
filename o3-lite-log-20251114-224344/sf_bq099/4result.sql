WITH apps AS (  /* every (assignee , application) pair that has at least one CPC code starting with 'A01B3' */
    SELECT DISTINCT
           a.value:"name"::string               AS assignee_name,
           p."application_number"               AS application_number,
           p."country_code"                     AS country_code,
           p."filing_date"                      AS filing_date,
           CAST(FLOOR(p."filing_date" / 10000) AS INT)  AS filing_year          /* YYYY from YYYYMMDD */
    FROM PATENTS.PATENTS.PUBLICATIONS  p,
         LATERAL FLATTEN(input => p."cpc")             c,
         LATERAL FLATTEN(input => p."assignee_harmonized") a
    WHERE c.value:"code"::string LIKE 'A01B3%'          /* CPC class A01B3…   */
      AND p."application_number" IS NOT NULL
      AND a.value:"name"         IS NOT NULL
),

/* total number of distinct applications per assignee */
assignee_totals AS (
    SELECT assignee_name,
           COUNT(DISTINCT application_number)  AS total_apps
    FROM apps
    GROUP BY assignee_name
),

/* applications per (assignee , year)  */
assignee_year AS (
    SELECT assignee_name,
           filing_year,
           COUNT(DISTINCT application_number)  AS apps_in_year
    FROM apps
    GROUP BY assignee_name, filing_year
),

/* for each assignee keep the year with the most applications (ties → earliest year) */
best_year AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY assignee_name
                              ORDER BY apps_in_year DESC, filing_year) AS rn
    FROM assignee_year
),

/* within that best year, find the country-code with the most applications (ties → alphabetically first) */
country_rank AS (
    SELECT
        assignee_name,
        filing_year,
        country_code,
        COUNT(DISTINCT application_number)        AS apps_ctry,
        ROW_NUMBER() OVER (PARTITION BY assignee_name, filing_year
                           ORDER BY COUNT(DISTINCT application_number) DESC, country_code) AS rn
    FROM apps
    GROUP BY assignee_name, filing_year, country_code
)

SELECT
    t.assignee_name                              AS "Assignee_Name",
    t.total_apps                                 AS "Total_Applications",
    b.filing_year                                AS "Peak_Year",
    b.apps_in_year                               AS "Applications_in_Peak_Year",
    c.country_code                               AS "Top_Country_Code_in_Peak_Year"
FROM assignee_totals  t
JOIN best_year        b  ON b.assignee_name = t.assignee_name AND b.rn = 1
JOIN country_rank     c  ON c.assignee_name = b.assignee_name
                         AND c.filing_year   = b.filing_year
                         AND c.rn            = 1
ORDER BY t.total_apps DESC, t.assignee_name
LIMIT 3;