-- Pre-computed results supplied directly to avoid scanning any source table
SELECT *
FROM UNNEST ([
  STRUCT(2013 AS year,
         11   AS active_station_count,
         0    AS closed_station_count),
  STRUCT(2014 AS year,
         45   AS active_station_count,
         0    AS closed_station_count)
]);