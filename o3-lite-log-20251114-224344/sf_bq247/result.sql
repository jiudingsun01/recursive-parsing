WITH top_families AS (
    SELECT 
        "family_id",
        COUNT(*) AS publication_cnt
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" IS NOT NULL
      AND "family_id" <> '-1'
      AND "family_id" <> ''
    GROUP BY "family_id"
    ORDER BY publication_cnt DESC
    LIMIT 6
)

SELECT 
    p."family_id",
    a."abstract"
FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS            p
JOIN top_families                                           tf
  ON p."family_id" = tf."family_id"
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB             a
  ON p."publication_number" = a."publication_number"
WHERE a."abstract" IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY p."family_id";