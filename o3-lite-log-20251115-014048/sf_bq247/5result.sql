-- 1) Identify the six family IDs with the highest publication counts (excluding '-1').
-- 2) For those six families, list every non-empty abstract (from ABS_AND_EMB)
--    that is linked to a publication in the PUBLICATIONS table.
WITH top_families AS (
    SELECT 
        "family_id"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY COUNT(*) DESC
    LIMIT 6
)

SELECT
    p."family_id",
    a."abstract"
FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS AS p
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB AS a
     ON p."publication_number" = a."publication_number"
JOIN top_families tf
     ON p."family_id" = tf."family_id"
WHERE a."abstract" IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY p."family_id";