SELECT state_name, top5_count
FROM (
  SELECT state_name, top5_count,
         ROW_NUMBER() OVER (ORDER BY top5_count DESC) AS rn
  FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_001823_71e9d54e`
)
WHERE rn = 4