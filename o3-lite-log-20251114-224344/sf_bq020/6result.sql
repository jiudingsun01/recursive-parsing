WITH variant_counts AS (
    SELECT 
        "reference_name",
        COUNT(*) AS "variant_count"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
    GROUP BY "reference_name"
)
SELECT 
    vc."reference_name" AS "reference_sequence_with_highest_variant_density"
FROM variant_counts vc
JOIN GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 ref
  ON vc."reference_name" = ref."name"
ORDER BY vc."variant_count" / ref."length" DESC
LIMIT 1;