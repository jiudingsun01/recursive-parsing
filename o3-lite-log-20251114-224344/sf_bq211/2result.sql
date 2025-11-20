WITH families_multiple_apps AS (
    SELECT "family_id"
    FROM PATENTS.PATENTS.PUBLICATIONS
    GROUP BY "family_id"
    HAVING COUNT(DISTINCT "application_number") > 1
),
cn_granted_2010_2023 AS (
    SELECT "publication_number",
           "family_id"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CN'
      AND "grant_date" BETWEEN 20100101 AND 20231231
)
SELECT COUNT(*) AS "num_patents"
FROM cn_granted_2010_2023 AS c
JOIN families_multiple_apps AS f
  ON c."family_id" = f."family_id";