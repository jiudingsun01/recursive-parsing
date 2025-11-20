SELECT
    ms.StyleName,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 1 THEN 1 END), 0) AS FirstPrefCount,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 2 THEN 1 END), 0) AS SecondPrefCount,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 3 THEN 1 END), 0) AS ThirdPrefCount
FROM Musical_Styles           AS ms
LEFT JOIN Musical_Preferences AS mp
       ON ms.StyleID = mp.StyleID
       AND mp.PreferenceSeq IN (1, 2, 3)
GROUP BY ms.StyleID, ms.StyleName
ORDER BY ms.StyleID;