WITH variant_counts AS (
    SELECT 
        "reference_name",
        COUNT(*) AS "variant_count"
    FROM 
        GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
    GROUP BY 
        "reference_name"
), reference_lengths AS (
    SELECT 
        "name" AS "reference_name",
        "length"
    FROM 
        GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
)
SELECT 
    vc."reference_name"
FROM 
    variant_counts vc
JOIN 
    reference_lengths rl
ON 
    vc."reference_name" = rl."reference_name"
ORDER BY 
    vc."variant_count" / rl."length" DESC
LIMIT 1;