SELECT 
    ref."name"                          AS reference_sequence_name
FROM (
        SELECT 
            "reference_name",
            COUNT(*)                    AS variant_count
        FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
        GROUP BY "reference_name"
     ) var
JOIN GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 ref
  ON var."reference_name" = ref."name"
ORDER BY (var.variant_count / ref."length") DESC
LIMIT 1;