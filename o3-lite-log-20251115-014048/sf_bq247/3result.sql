-- 1) Find the six family_ids (excluding '-1') with the highest number of publications
WITH top_families AS (
    SELECT 
        "family_id"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY COUNT(*) DESC
    LIMIT 6
)

-- 2) For those top families, list every non-empty abstract from their publications
SELECT
    p."family_id",
    a."abstract"
FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS        AS p
JOIN top_families                                       AS tf
      ON p."family_id" = tf."family_id"
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB          AS a
      ON a."publication_number" = p."publication_number"
WHERE a."abstract" IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY
    p."family_id",
    a."publication_number";