WITH alive_1995 AS (
  SELECT
    UPPER(spc_latin) AS species_scientific_name,
    COUNT(*) AS alive_1995_count
  FROM `bigquery-public-data.new_york.tree_census_1995`
  WHERE status != 'Dead' AND spc_latin IS NOT NULL AND spc_latin != ''
  GROUP BY species_scientific_name
),
alive_2015 AS (
  SELECT
    UPPER(spc_latin) AS species_scientific_name,
    COUNT(*) AS alive_2015_count
  FROM `bigquery-public-data.new_york.tree_census_2015`
  WHERE status = 'Alive' AND spc_latin IS NOT NULL AND spc_latin != ''
  GROUP BY species_scientific_name
)
SELECT
  COALESCE(a95.species_scientific_name, a15.species_scientific_name) AS species_scientific_name,
  IFNULL(a95.alive_1995_count, 0) AS alive_1995_count,
  IFNULL(a15.alive_2015_count, 0) AS alive_2015_count,
  IFNULL(a15.alive_2015_count, 0) - IFNULL(a95.alive_1995_count, 0) AS difference
FROM alive_1995 a95
FULL OUTER JOIN alive_2015 a15
ON a95.species_scientific_name = a15.species_scientific_name
ORDER BY species_scientific_name