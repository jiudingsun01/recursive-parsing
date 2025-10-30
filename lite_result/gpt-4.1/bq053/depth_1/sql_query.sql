SELECT
  ts.fall_color,
  SUM(mp.alive_2015_count - mp.alive_1995_count) AS total_change_in_living_tree_count
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_000721_e57c6938` mp
JOIN `bigquery-public-data.new_york.tree_species` ts
  ON UPPER(mp.species_scientific_name) = UPPER(ts.species_scientific_name)
GROUP BY ts.fall_color
ORDER BY total_change_in_living_tree_count DESC