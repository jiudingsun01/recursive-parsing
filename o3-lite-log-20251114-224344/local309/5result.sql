WITH final_rounds AS (
    /* Find the last (highest) round number for every year */
    SELECT 
        "year",
        MAX("round") AS final_round
    FROM races
    GROUP BY "year"
),
driver_champions AS (
    /* Driver standings after the final round – keep only the champion (position = 1) */
    SELECT 
        r."year",
        d."forename" || ' ' || d."surname" AS driver_full_name,
        ds."points"
    FROM driver_standings ds
    JOIN races r               ON r."race_id" = ds."race_id"
    JOIN final_rounds fr       ON fr."year" = r."year" 
                              AND fr.final_round = r."round"
    JOIN drivers d             ON d."driver_id" = ds."driver_id"
    WHERE ds."position" = 1
),
constructor_champions AS (
    /* Constructor standings after the final round – keep only the champion (position = 1) */
    SELECT
        r."year",
        c."name"  AS constructor_name,
        cs."points"
    FROM constructor_standings cs
    JOIN races r               ON r."race_id" = cs."race_id"
    JOIN final_rounds fr       ON fr."year" = r."year"
                              AND fr.final_round = r."round"
    JOIN constructors c        ON c."constructor_id" = cs."constructor_id"
    WHERE cs."position" = 1
)
SELECT 
    dc."year",
    dc.driver_full_name  AS best_driver,
    cc.constructor_name  AS best_constructor
FROM driver_champions dc
JOIN constructor_champions cc USING ("year")
ORDER BY dc."year";