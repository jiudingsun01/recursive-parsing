SELECT 
  usaf,
  wban,
  name,
  rainy_days_2023,
  rainy_days_2022
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_235110_549f73d7`
WHERE rainy_days_2023 < rainy_days_2022