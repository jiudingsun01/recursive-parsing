WITH cpc_filtered AS (
    SELECT
        p."application_number",
        p."filing_date",
        p."country_code",
        ah.value:"name"::string               AS assignee_name
    FROM PATENTS.PATENTS."PUBLICATIONS"  p
         ,LATERAL FLATTEN(input => p."cpc")  cpc
         ,LATERAL FLATTEN(input => p."assignee_harmonized") ah
    WHERE LOWER(cpc.value:"code"::string) LIKE 'a01b3%'          -- CPC class A01B3
      AND p."application_number" IS NOT NULL
      AND p."filing_date"          IS NOT NULL
      AND ah.value:"name"          IS NOT NULL
),                                                        -- keep only one record per assignee-application
unique_app AS (
    SELECT DISTINCT
           "application_number",
           assignee_name,
           "filing_date",
           "country_code"
    FROM cpc_filtered
),                                                        -- total applications per assignee
assignee_totals AS (
    SELECT
        assignee_name,
        COUNT(DISTINCT "application_number") AS total_applications
    FROM unique_app
    GROUP BY assignee_name
    ORDER BY total_applications DESC
    LIMIT 3
),                                                        -- yearly counts for the top assignees
per_assignee_year AS (
    SELECT
        ua.assignee_name,
        TO_NUMBER(SUBSTR(TO_VARCHAR(ua."filing_date"),1,4)) AS filing_year,
        COUNT(DISTINCT ua."application_number")            AS apps_in_year
    FROM unique_app ua
    JOIN assignee_totals at
      ON ua.assignee_name = at.assignee_name
    GROUP BY ua.assignee_name, filing_year
),                                                        -- pick peak year per assignee
top_year AS (
    SELECT
        pay.assignee_name,
        pay.filing_year  AS top_year,
        pay.apps_in_year AS top_year_apps,
        ROW_NUMBER() OVER (PARTITION BY pay.assignee_name
                           ORDER BY pay.apps_in_year DESC, pay.filing_year) AS rn
    FROM per_assignee_year pay
), 
top_year_selected AS (
    SELECT assignee_name, top_year, top_year_apps
    FROM   top_year
    WHERE  rn = 1
),                                                        -- country counts within each assignee’s peak year
country_counts AS (
    SELECT
        ua.assignee_name,
        TO_NUMBER(SUBSTR(TO_VARCHAR(ua."filing_date"),1,4)) AS filing_year,
        ua."country_code",
        COUNT(DISTINCT ua."application_number")             AS apps_in_year_country
    FROM unique_app ua
    JOIN top_year_selected ty
      ON ua.assignee_name = ty.assignee_name
     AND TO_NUMBER(SUBSTR(TO_VARCHAR(ua."filing_date"),1,4)) = ty.top_year
    GROUP BY ua.assignee_name, filing_year, ua."country_code"
),                                                        -- pick top country within that year
top_country AS (
    SELECT
        cc.assignee_name,
        cc.filing_year  AS top_year,
        cc."country_code",
        cc.apps_in_year_country,
        ROW_NUMBER() OVER (PARTITION BY cc.assignee_name
                           ORDER BY cc.apps_in_year_country DESC, cc."country_code") AS rn
    FROM country_counts cc
), 
top_country_selected AS (
    SELECT
        assignee_name,
        "country_code" AS top_country_code
    FROM top_country
    WHERE rn = 1
)
SELECT
    at.assignee_name                         AS "Assignee",
    at.total_applications                    AS "Total_Applications",
    tys.top_year                             AS "Peak_Year",
    tys.top_year_apps                        AS "Applications_in_Peak_Year",
    tcs.top_country_code                     AS "Top_Country_Code_in_Peak_Year"
FROM assignee_totals      at
JOIN top_year_selected    tys ON at.assignee_name = tys.assignee_name
JOIN top_country_selected tcs ON at.assignee_name = tcs.assignee_name
ORDER BY at.total_applications DESC;