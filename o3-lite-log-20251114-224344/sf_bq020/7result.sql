SELECT
    d."reference_name"
FROM (
    SELECT
        r."name"                    AS "reference_name",
        cnts."variant_count",
        r."length",
        cnts."variant_count" / r."length" AS "variant_density"
    FROM
        GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703 AS r
    JOIN (
        SELECT
            "reference_name",
            COUNT(*) AS "variant_count"
        FROM
            GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703
        GROUP BY
            "reference_name"
    ) AS cnts
      ON cnts."reference_name" = r."name"
) AS d
ORDER BY
    d."variant_density" DESC
LIMIT 1;