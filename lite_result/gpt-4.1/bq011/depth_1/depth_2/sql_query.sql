SELECT COUNT(DISTINCT user_pseudo_id) AS distinct_user_count
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251029_230911_631d3f1a`
WHERE total_engagement_jan1to7 > 0
  AND total_engagement_jan6to7 = 0