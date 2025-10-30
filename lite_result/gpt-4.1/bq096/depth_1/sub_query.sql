SELECT 
  year,
  MIN(eventdate) AS min_qualifying_eventdate
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_013710_8436a7c1`
WHERE EXTRACT(MONTH FROM eventdate) > 1
  AND total_sightings > 10
GROUP BY year