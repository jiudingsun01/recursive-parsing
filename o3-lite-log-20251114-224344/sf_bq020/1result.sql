WITH variant_counts AS (
    SELECT
        v."reference_name",
        COUNT(*) AS variant_count
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_TRANSCRIPTOME_201703 AS v
    GROUP BY v."reference_name"
),
densities AS (
    SELECT
        r."name"                       AS reference_name,
        r."length",
        vc.variant_count,
        vc.variant_count / r."length"  AS variant_density
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 AS r
    JOIN variant_counts AS vc
      ON r."name" = vc."reference_name"
)
SELECT reference_name
FROM densities
ORDER BY variant_density DESC
LIMIT 1;