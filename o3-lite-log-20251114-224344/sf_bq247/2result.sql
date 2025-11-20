WITH top_families AS (       -- 1. Find the six families with the most publications
    SELECT
        "family_id",
        COUNT(*) AS pub_cnt
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY pub_cnt DESC
    LIMIT 6
),

family_pubs AS (             -- 2. All publications that belong to those families
    SELECT
        p."family_id",
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS AS p
    JOIN top_families AS tf
      ON p."family_id" = tf."family_id"
)

-- 3. Join with abstracts and return non-empty ones
SELECT
    fp."family_id",
    a."abstract"
FROM family_pubs AS fp
JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB AS a
  ON fp."publication_number" = a."publication_number"
WHERE a."abstract" IS NOT NULL
  AND TRIM(a."abstract") <> ''
ORDER BY fp."family_id";