SELECT
  user_pseudo_id,
  SUM(CASE WHEN event_date BETWEEN '20210101' AND '20210107' THEN total_positive_engagement_time_msec ELSE 0 END) AS total_engagement_jan1to7,
  SUM(CASE WHEN event_date IN ('20210106', '20210107') THEN total_positive_engagement_time_msec ELSE 0 END) AS total_engagement_jan6to7
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_230850_f75e4f15`
GROUP BY user_pseudo_id