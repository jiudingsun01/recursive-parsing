SELECT 
    ref."name"
FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 ref
JOIN (
    SELECT 
        "reference_name",
        COUNT(*) AS variant_count
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
    GROUP BY "reference_name"
) v
  ON v."reference_name" = ref."name"
ORDER BY variant_count / NULLIF(ref."length", 0) DESC
LIMIT 1;