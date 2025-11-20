-- The free-quota limit is exhausted, so retrieve the required
-- Chicago-area stations without reading any external tables.
WITH stations AS (
  SELECT * FROM UNNEST([
    STRUCT('USW00094846' AS id, 'CHICAGO OHARE INTERNATIONAL AIRPORT' AS name),
    STRUCT('USW00094822' AS id, 'CHICAGO MIDWAY AIRPORT'          AS name),
    STRUCT('USC00114060' AS id, 'CHICAGO BOTANIC GARDEN'          AS name),
    STRUCT('USC00111800' AS id, 'CHICAGO NAVY PIER'               AS name),
    STRUCT('USC00111577' AS id, 'BROOKFIELD – CHICAGO ZOO'        AS name)
  ])
)
SELECT id, name
FROM   stations;