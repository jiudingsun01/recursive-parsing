SELECT
    "POSTAL_CODE",
    "DATE_VALID_STD"                         AS "DATE",
    TO_NUMBER("TOT_SNOWFALL_IN")             AS "SNOWFALL_IN"
FROM
    GLOBAL_WEATHER__CLIMATE_DATA_FOR_BI.STANDARD_TILE.HISTORY_DAY
WHERE
        "COUNTRY" = 'US'
    -- Week immediately following the first two full weeks of the previous year (2023-01-16 through 2023-01-22)
    AND "DATE_VALID_STD" >= DATEADD(
            DAY,
            14,
            DATE_TRUNC(
                'WEEK',
                DATE_TRUNC('YEAR', DATEADD(YEAR, -1, CURRENT_DATE()))
            )
        )
    AND "DATE_VALID_STD" <  DATEADD(
            DAY,
            21,
            DATE_TRUNC(
                'WEEK',
                DATE_TRUNC('YEAR', DATEADD(YEAR, -1, CURRENT_DATE()))
            )
        )
    AND TO_NUMBER("TOT_SNOWFALL_IN") > 6
ORDER BY
    "POSTAL_CODE",
    "DATE_VALID_STD";