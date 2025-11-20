-- 1) Find the six family_ids (≠ '-1') with the largest number of publications
WITH top_families AS (
    SELECT
        "family_id"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY COUNT(*) DESC
    LIMIT 6
)

-- 2) For those top families, list every non-empty abstract found in ABS_AND_EMB
SELECT
    p."family_id",
    p."publication_number",
    a."abstract"
FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS            AS p
JOIN top_families                                           AS tf
      ON p."family_id" = tf."family_id"
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB             AS a
      ON p."publication_number" = a."publication_number"
WHERE a."abstract" IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY
    p."family_id",
    p."publication_number";