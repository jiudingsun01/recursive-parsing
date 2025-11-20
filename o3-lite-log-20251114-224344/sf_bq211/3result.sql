WITH cn_granted_2010_2023 AS (
    /* 1. Patents granted in China (CN) between 2010-01-01 and 2023-12-31 */
    SELECT 
        "publication_number",
        "family_id",
        "application_number"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE 
        "country_code" = 'CN'
        AND "grant_date" BETWEEN 20100101 AND 20231231
        -- retain only rows that have a non-null application number
        AND "application_number" IS NOT NULL
), family_application_counts AS (
    /* 2. Count distinct applications per family across the whole table */
    SELECT 
        "family_id",
        COUNT(DISTINCT "application_number") AS app_cnt
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "application_number" IS NOT NULL
    GROUP BY "family_id"
), eligible_families AS (
    /* 3. Families with more than one distinct application */
    SELECT "family_id"
    FROM family_application_counts
    WHERE app_cnt > 1
)
SELECT 
    COUNT(DISTINCT cg."publication_number") AS patents_with_multi_application_families
FROM cn_granted_2010_2023 cg
JOIN eligible_families ef
  ON cg."family_id" = ef."family_id";