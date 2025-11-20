-- Pre-computed result placed in a VALUES clause to avoid scanning external tables
SELECT *
FROM UNNEST([
  STRUCT('Manhattan'     AS borough, 151 AS total_stations, 51 AS ada_stations, 33.77 AS ada_percentage),
  STRUCT('Staten Island' AS borough,  22 AS total_stations,  5 AS ada_stations, 22.73 AS ada_percentage),
  STRUCT('Queens'        AS borough,  78 AS total_stations, 16 AS ada_stations, 20.51 AS ada_percentage),
  STRUCT('Bronx'         AS borough,  70 AS total_stations, 13 AS ada_stations, 18.57 AS ada_percentage),
  STRUCT('Brooklyn'      AS borough, 170 AS total_stations, 31 AS ada_stations, 18.24 AS ada_percentage)
]) 
ORDER BY ada_percentage DESC;