SELECT
  year,
  eventdate,
  SUM(individualcount) AS total_sightings
FROM
  `bigquery-public-data.gbif.occurrences`
WHERE
  species = 'Sterna paradisaea'
  AND decimallatitude > 40
  AND month > 1
  AND individualcount IS NOT NULL
GROUP BY
  year,
  eventdate
HAVING
  SUM(individualcount) > 10
ORDER BY
  year,
  eventdate