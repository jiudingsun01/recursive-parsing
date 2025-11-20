WITH variant_counts AS (
    SELECT
        "reference_name",
        COUNT(*) AS "variant_count"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_TRANSCRIPTOME_201703
    GROUP BY "reference_name"
)

SELECT
    v."reference_name"
FROM variant_counts v
JOIN GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 l
  ON v."reference_name" = l."name"
ORDER BY (v."variant_count" / l."length") DESC
LIMIT 1;