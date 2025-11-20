WITH multi_app_families AS (
    /* Families that have more than one distinct application */
    SELECT
        "family_id"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "family_id" IS NOT NULL
    GROUP BY "family_id"
    HAVING COUNT(DISTINCT "application_number") > 1
),
cn_granted_2010_2023 AS (
    /* CN patents granted between 2010-01-01 and 2023-12-31 */
    SELECT
        "publication_number",
        "family_id"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CN'
      AND "grant_date" BETWEEN 20100101 AND 20231231
      AND "family_id" IS NOT NULL
)
SELECT
    COUNT(DISTINCT c."publication_number") AS "num_cn_granted_patents_in_multi_app_families"
FROM cn_granted_2010_2023 AS c
JOIN multi_app_families AS m
  ON c."family_id" = m."family_id";