WITH ranked_families AS (
    SELECT
        "family_id",
        COUNT(*) AS pub_count
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
),
top_families AS (
    SELECT
        "family_id"
    FROM ranked_families
    ORDER BY pub_count DESC
    LIMIT 6
)
SELECT DISTINCT
    p."family_id",
    ae."abstract"
FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS            AS p
JOIN top_families                                           AS tf
  ON p."family_id" = tf."family_id"
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB              AS ae
  ON ae."publication_number" = p."publication_number"
WHERE ae."abstract" IS NOT NULL
  AND TRIM(ae."abstract") <> ''
ORDER BY p."family_id";