WITH variant_counts AS (
    SELECT 
        "reference_name",
        COUNT(*) AS variant_count
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
    GROUP BY "reference_name"
),
variant_density AS (
    SELECT 
        r."name"                                          AS reference_sequence_name,
        r."length",
        vc.variant_count,
        vc.variant_count / r."length"                     AS variant_density
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 r
    JOIN variant_counts vc
      ON vc."reference_name" = r."name"
)
SELECT 
    reference_sequence_name
FROM variant_density
ORDER BY variant_density DESC
LIMIT 1;