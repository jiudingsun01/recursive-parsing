WITH pubs_a61 AS (
    /* explode both assignee and CPC arrays so we can filter on CPC codes */
    SELECT DISTINCT
           p."publication_number",
           p."country_code",
           FLOOR(p."publication_date" / 10000)          AS pub_year,
           TRIM(UPPER(a.value:"name"::string))           AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS p
         ,LATERAL FLATTEN(input => p."assignee_harmonized") a
         ,LATERAL FLATTEN(input => p."cpc")               c
    WHERE a.value:"name" IS NOT NULL
      AND c.value:"code"::string LIKE 'A61%'
),
assignee_year_counts AS (
    /* count A61 publications per assignee per year */
    SELECT assignee_name,
           pub_year,
           COUNT(DISTINCT "publication_number") AS num_pubs
    FROM pubs_a61
    GROUP BY assignee_name, pub_year
),
assignee_peak AS (
    /* busiest year per assignee */
    SELECT assignee_name,
           pub_year        AS busiest_year,
           num_pubs,
           ROW_NUMBER() OVER (PARTITION BY assignee_name
                              ORDER BY num_pubs DESC) AS rn
    FROM assignee_year_counts
),
top_assignee AS (
    /* the assignee with the highest number of A61 publications in its busiest year */
    SELECT assignee_name,
           busiest_year
    FROM assignee_peak
    WHERE rn = 1
    QUALIFY ROW_NUMBER() OVER (ORDER BY num_pubs DESC) = 1
),
jurisdictions_ranked AS (
    /* count publications by jurisdiction for that assignee during its busiest year */
    SELECT p."country_code",
           COUNT(DISTINCT p."publication_number") AS num_pubs,
           ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT p."publication_number") DESC) AS rn
    FROM pubs_a61 p
    JOIN top_assignee t
      ON p.assignee_name = t.assignee_name
     AND p.pub_year      = t.busiest_year
    GROUP BY p."country_code"
)
SELECT LISTAGG("country_code", ',') 
       WITHIN GROUP (ORDER BY num_pubs DESC, "country_code") AS top_jurisdictions
FROM jurisdictions_ranked
WHERE rn <= 5;