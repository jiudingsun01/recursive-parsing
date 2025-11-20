WITH pub_codes AS (       /* all publications that have an IPC or CPC code starting with A61 */
    /* from IPC */
    SELECT
        p."publication_number",
        p."country_code",
        p."publication_date",
        p."assignee_harmonized"
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."ipc") f
    WHERE f.value:"code"::string LIKE 'A61%'

    UNION ALL

    /* from CPC */
    SELECT
        p."publication_number",
        p."country_code",
        p."publication_date",
        p."assignee_harmonized"
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."cpc") f
    WHERE f.value:"code"::string LIKE 'A61%'
),

pub_class AS (               /* de-duplicate */
    SELECT DISTINCT
        "publication_number",
        "country_code",
        "publication_date",
        "assignee_harmonized"
    FROM pub_codes
),

pub_assignee AS (            /* explode harmonized assignee array */
    SELECT
        pc."publication_number",
        pc."country_code",
        pc."publication_date",
        a.value:"name"::string AS assignee_name
    FROM pub_class pc,
         LATERAL FLATTEN(input => pc."assignee_harmonized") a
    WHERE a.value:"name" IS NOT NULL
),

top_assignee AS (            /* identify the most active assignee in A61 */
    SELECT assignee_name
    FROM (
        SELECT
            assignee_name,
            ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT "publication_number") DESC) AS rn
        FROM pub_assignee
        GROUP BY assignee_name
    )
    WHERE rn = 1
),

assignee_pubs AS (           /* publications belonging to the top assignee */
    SELECT pa.*
    FROM pub_assignee pa
    JOIN top_assignee ta
      ON pa.assignee_name = ta.assignee_name
),

top_year AS (                /* busiest publication year for the top assignee */
    SELECT pub_year
    FROM (
        SELECT
            FLOOR("publication_date" / 10000) AS pub_year,
            ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT "publication_number") DESC) AS rn
        FROM assignee_pubs
        GROUP BY pub_year
    )
    WHERE rn = 1
),

country_rank AS (            /* top 5 jurisdictions in that busiest year */
    SELECT
        ap."country_code",
        COUNT(DISTINCT ap."publication_number") AS country_pubs
    FROM assignee_pubs ap
    JOIN top_year ty
      ON FLOOR(ap."publication_date" / 10000) = ty.pub_year
    GROUP BY ap."country_code"
    ORDER BY country_pubs DESC
    LIMIT 5
)

SELECT LISTAGG("country_code", ',') 
       WITHIN GROUP (ORDER BY country_pubs DESC, "country_code") AS top_jurisdictions
FROM country_rank;