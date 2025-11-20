WITH
/* 1. Publications having a CPC code that starts with A61 */
a61_cpc AS (
    SELECT DISTINCT
        p."publication_number" AS publication_number,
        p."country_code"       AS country_code,
        YEAR(TO_DATE(p."publication_date"::string,'YYYYMMDD')) AS pub_year,
        ah.value:"name"::string                                  AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."assignee_harmonized") ah,
         LATERAL FLATTEN(input => p."cpc") cl
    WHERE cl.value:"code"::string LIKE 'A61%'
),

/* 2. Publications having an IPC code that starts with A61 */
a61_ipc AS (
    SELECT DISTINCT
        p."publication_number" AS publication_number,
        p."country_code"       AS country_code,
        YEAR(TO_DATE(p."publication_date"::string,'YYYYMMDD')) AS pub_year,
        ah.value:"name"::string                                  AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."assignee_harmonized") ah,
         LATERAL FLATTEN(input => p."ipc") cl
    WHERE cl.value:"code"::string LIKE 'A61%'
),

/* 3. Combine CPC-based and IPC-based results */
a61_pubs AS (
    SELECT * FROM a61_cpc
    UNION
    SELECT * FROM a61_ipc
),

/* 4. Count publications per assignee per year */
busy_years AS (
    SELECT
        assignee_name,
        pub_year,
        COUNT(DISTINCT publication_number) AS pub_count
    FROM a61_pubs
    WHERE assignee_name IS NOT NULL
      AND assignee_name <> ''
    GROUP BY assignee_name, pub_year
),

/* 5. Determine each assignee’s busiest year */
assignee_busiest AS (
    SELECT
        assignee_name,
        pub_year  AS busiest_year,
        pub_count,
        ROW_NUMBER() OVER (PARTITION BY assignee_name
                           ORDER BY pub_count DESC, pub_year) AS rn
    FROM busy_years
),
assignee_max_year AS (
    SELECT assignee_name, busiest_year, pub_count
    FROM   assignee_busiest
    WHERE  rn = 1
),

/* 6. Select the single most-active assignee overall */
top_assignee AS (
    SELECT *
    FROM   assignee_max_year
    ORDER BY pub_count DESC
    LIMIT 1
),

/* 7. Count that assignee’s publications by jurisdiction in their busiest year */
top_countries AS (
    SELECT
        ap.country_code,
        COUNT(DISTINCT ap.publication_number) AS cnt
    FROM a61_pubs ap
    JOIN top_assignee ta
      ON ap.assignee_name = ta.assignee_name
     AND ap.pub_year      = ta.busiest_year
    GROUP BY ap.country_code
    ORDER BY cnt DESC
    LIMIT 5
)

/* 8. Return the five most-frequent country codes, comma-separated */
SELECT LISTAGG(country_code, ',') WITHIN GROUP (ORDER BY cnt DESC, country_code)
       AS top_5_jurisdictions
FROM   top_countries;