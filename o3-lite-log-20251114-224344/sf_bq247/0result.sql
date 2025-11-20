WITH family_counts AS (
    SELECT 
        "family_id",
        COUNT(*) AS pub_count
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" IS NOT NULL
      AND "family_id" <> '-1'
    GROUP BY "family_id"
),
top_families AS (
    SELECT 
        "family_id"
    FROM (
        SELECT 
            "family_id",
            pub_count,
            ROW_NUMBER() OVER (ORDER BY pub_count DESC) AS rn
        FROM family_counts
    )
    WHERE rn <= 6
),
family_pubs AS (
    SELECT 
        p."family_id",
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    JOIN top_families tf
      ON p."family_id" = tf."family_id"
)
SELECT 
    fp."family_id",
    ae."abstract"
FROM family_pubs fp
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae
  ON fp."publication_number" = ae."publication_number"
WHERE ae."abstract" IS NOT NULL
  AND TRIM(ae."abstract") <> ''
ORDER BY fp."family_id";