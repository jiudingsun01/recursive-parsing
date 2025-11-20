/* 1) Find the 6 family_ids (excluding ‘-1’) with the highest publication counts.
   2) List every publication belonging to those families that has a non-empty abstract
      in ABS_AND_EMB, returning the family_id, publication_number, and abstract.      */

WITH top_families AS (
    SELECT
        "family_id"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS"
    WHERE "family_id" <> '-1'
    GROUP BY "family_id"
    ORDER BY COUNT(*) DESC
    LIMIT 6
),
family_pubs AS (
    SELECT
        p."family_id",
        p."publication_number"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."PUBLICATIONS" p
    JOIN top_families tf
      ON p."family_id" = tf."family_id"
),
non_empty_abs AS (
    SELECT
        "publication_number",
        "abstract"
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE."ABS_AND_EMB"
    WHERE "abstract" IS NOT NULL
      AND TRIM("abstract") <> ''
)
SELECT
    fp."family_id",
    fp."publication_number",
    nea."abstract"
FROM family_pubs      fp
JOIN non_empty_abs    nea
  ON fp."publication_number" = nea."publication_number"
ORDER BY
    fp."family_id",
    fp."publication_number";