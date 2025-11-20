SELECT
       "NUMBER"       AS "ADDRESS_NUMBER",
       "STREET"       AS "STREET_NAME",
       "STREET_TYPE"
FROM   "US_ADDRESSES__POI"."CYBERSYN"."US_ADDRESSES"
WHERE  "ID_ZIP"   = 'zip/34141'            -- Florida’s largest ZIP Code area (Ochopee, FL)
  AND  "ID_STATE" = 'geoId/12'             -- Florida
ORDER  BY "LATITUDE" DESC                  -- northern-most first
LIMIT  10;