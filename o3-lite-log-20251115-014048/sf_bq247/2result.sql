WITH top_families AS (
    -- 1. Identify the six families with the most publications (excluding family_id = '-1')
    SELECT "family_id"
    FROM "PATENTS_GOOGLE"."PATENTS_GOOGLE"."PUBLICATIONS"
    WHERE "family_id" IS NOT NULL
      AND "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY COUNT(*) DESC
    LIMIT 6
)

-- 2. Return every non-empty abstract (from ABS_AND_EMB) associated with publications
--    that belong to those top six families
SELECT
    p."family_id",
    a."abstract"
FROM "PATENTS_GOOGLE"."PATENTS_GOOGLE"."PUBLICATIONS"      p
JOIN top_families                                         tf  ON p."family_id" = tf."family_id"
JOIN "PATENTS_GOOGLE"."PATENTS_GOOGLE"."ABS_AND_EMB"      a   ON p."publication_number" = a."publication_number"
WHERE TRIM(a."abstract") IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY p."family_id";