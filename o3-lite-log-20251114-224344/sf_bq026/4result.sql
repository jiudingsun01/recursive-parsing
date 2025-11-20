WITH pub_a61 AS (   -- publications having at least one CPC code starting with 'A61'
    SELECT DISTINCT
        p."publication_number",
        p."publication_date",
        p."country_code",
        ah.value:"name"::string AS assignee_name
    FROM PATENTS.PATENTS.PUBLICATIONS p
         , LATERAL FLATTEN(input => p."assignee_harmonized") ah
         , LATERAL FLATTEN(input => p."cpc") c
    WHERE c.value:"code"::string ILIKE 'A61%'
),
top_assignee AS (   -- assignee with the most A61 publications overall
    SELECT assignee_name
    FROM pub_a61
    GROUP BY assignee_name
    ORDER BY COUNT(DISTINCT "publication_number") DESC
    LIMIT 1
),
busiest_year AS (   -- the busiest year for that assignee
    SELECT FLOOR("publication_date" / 10000) AS yr
    FROM pub_a61
    JOIN top_assignee USING (assignee_name)
    GROUP BY yr
    ORDER BY COUNT(DISTINCT "publication_number") DESC
    LIMIT 1
),
top_jurisdictions AS (  -- five jurisdictions with most filings in that busiest year
    SELECT
        "country_code",
        COUNT(DISTINCT "publication_number") AS cnt
    FROM pub_a61
    JOIN top_assignee USING (assignee_name)
    JOIN busiest_year b
      ON FLOOR("publication_date" / 10000) = b.yr
    GROUP BY "country_code"
    ORDER BY cnt DESC
    LIMIT 5
)
SELECT LISTAGG("country_code", ',') WITHIN GROUP (ORDER BY cnt DESC) AS top_5_jurisdictions
FROM top_jurisdictions;