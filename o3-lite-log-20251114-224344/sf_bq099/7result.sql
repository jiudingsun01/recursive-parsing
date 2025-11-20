WITH pubs_cpc AS (
    /* 1. explode CPC and assignee_harmonized, keep only CPC codes that start with A01B3 */
    SELECT
        p."application_number"                                AS app_num,
        p."filing_date"                                       AS filing_date,
        p."country_code"                                      AS country_code,
        UPPER(ass.value:"name"::STRING)                       AS assignee_name,
        REPLACE(cpc_item.value:"code"::STRING, ' ', '')       AS cpc_code
    FROM PATENTS.PATENTS.PUBLICATIONS p
         ,LATERAL FLATTEN(input => p."cpc")              cpc_item
         ,LATERAL FLATTEN(input => p."assignee_harmonized") ass
    WHERE REPLACE(cpc_item.value:"code"::STRING, ' ', '') LIKE 'A01B3%'      -- CPC class A01B3…
          AND ass.value:"name" IS NOT NULL
          AND p."application_number" IS NOT NULL
          AND p."filing_date" IS NOT NULL
), pubs_dedup AS (
    /* 2. deduplicate by assignee & application (one row per application) */
    SELECT DISTINCT
           assignee_name,
           app_num,
           filing_date,
           country_code,
           CAST(FLOOR(filing_date/10000) AS INT)  AS year            -- convert YYYYMMDD→YYYY
    FROM pubs_cpc
), top_assignees AS (
    /* 3. top-3 assignees by total number of applications */
    SELECT
        assignee_name,
        COUNT(DISTINCT app_num) AS total_apps
    FROM pubs_dedup
    GROUP BY assignee_name
    ORDER BY total_apps DESC
    LIMIT 3
), assignee_year_cnt AS (
    /* 4. application count per (assignee, year) for the top-3 assignees */
    SELECT
        d.assignee_name,
        d.year,
        COUNT(DISTINCT d.app_num) AS year_apps,
        ROW_NUMBER() OVER (PARTITION BY d.assignee_name
                           ORDER BY COUNT(DISTINCT d.app_num) DESC, d.year) AS rn_year
    FROM pubs_dedup d
    WHERE d.assignee_name IN (SELECT assignee_name FROM top_assignees)
    GROUP BY d.assignee_name, d.year
), top_year AS (
    /* 5. keep the year with most applications for each assignee */
    SELECT
        assignee_name,
        year                AS top_year,
        year_apps
    FROM assignee_year_cnt
    WHERE rn_year = 1
), country_cnt AS (
    /* 6. within each (assignee, top_year) find most frequent country_code */
    SELECT
        d.assignee_name,
        d.year,
        d.country_code,
        COUNT(DISTINCT d.app_num) AS cnt_country,
        ROW_NUMBER() OVER (PARTITION BY d.assignee_name, d.year
                           ORDER BY COUNT(DISTINCT d.app_num) DESC, d.country_code) AS rn_country
    FROM pubs_dedup d
    JOIN top_year ty
      ON  d.assignee_name = ty.assignee_name
      AND d.year          = ty.top_year
    GROUP BY d.assignee_name, d.year, d.country_code
), top_country AS (
    SELECT
        assignee_name,
        year        AS top_year,
        country_code AS top_country_code
    FROM country_cnt
    WHERE rn_country = 1
)
SELECT
    ta.assignee_name                            AS "ASSIGNEE_NAME",
    ta.total_apps                               AS "TOTAL_APPLICATIONS",
    ty.top_year                                 AS "YEAR_WITH_MOST_APPLICATIONS",
    ty.year_apps                                AS "APPLICATIONS_IN_THAT_YEAR",
    tc.top_country_code                         AS "TOP_COUNTRY_CODE_IN_THAT_YEAR"
FROM top_assignees ta
JOIN top_year     ty ON ta.assignee_name = ty.assignee_name
JOIN top_country  tc ON ty.assignee_name = tc.assignee_name
                    AND ty.top_year      = tc.top_year
ORDER BY ta.total_apps DESC, ta.assignee_name;