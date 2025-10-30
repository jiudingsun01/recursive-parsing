SELECT COUNT(DISTINCT user_pseudo_id) AS num_users
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_165510_6db8423b`
WHERE engagement_time_msec_7days > 0
  AND engagement_time_msec_2days = 0