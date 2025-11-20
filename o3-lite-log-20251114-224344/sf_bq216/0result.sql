WITH focal AS (
    /* 1.  Focal patent and its filing year */
    SELECT
        "publication_number",
        FLOOR(
            COALESCE(
                NULLIF("filing_date", 0),
                NULLIF("priority_date", 0),
                "publication_date"
            ) / 10000
        )::INT AS filing_year
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "publication_number" = 'US-9741766-B2'
),

focal_cpc4 AS (
    /* 2.  Distinct 4-digit CPC codes of the focal patent */
    SELECT DISTINCT
        SUBSTR(c.value:"code"::STRING, 1, 4) AS cpc4
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."cpc") c,
         focal f
    WHERE p."publication_number" = f."publication_number"
      AND c.value:"code" IS NOT NULL
),

same_year_pubs AS (
    /* 3.  Patents (except the focal one) with same filing year */
    SELECT
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN focal f
      ON FLOOR(
             COALESCE(
                 NULLIF(p."filing_date", 0),
                 NULLIF(p."priority_date", 0),
                 p."publication_date"
             ) / 10000
         )::INT = f.filing_year
    WHERE p."publication_number" <> f."publication_number"
),

pubs_cpc4 AS (
    /* 4.  4-digit CPC codes for same-year patents */
    SELECT
        sy."publication_number",
        SUBSTR(c.value:"code"::STRING, 1, 4) AS cpc4
    FROM same_year_pubs sy
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
      ON p."publication_number" = sy."publication_number",
         LATERAL FLATTEN(input => p."cpc") c
    WHERE c.value:"code" IS NOT NULL
),

overlap AS (
    /* 5.  Count CPC overlap with the focal patent */
    SELECT
        pc."publication_number",
        COUNT(DISTINCT pc.cpc4) AS overlap_cnt
    FROM pubs_cpc4 pc
    JOIN focal_cpc4 fc
      ON pc.cpc4 = fc.cpc4
    GROUP BY pc."publication_number"
)

SELECT
    "publication_number"
FROM overlap
ORDER BY
    overlap_cnt DESC,
    "publication_number"
LIMIT 5;