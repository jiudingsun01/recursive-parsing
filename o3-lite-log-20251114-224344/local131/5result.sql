SELECT
    ms.StyleID,
    ms.StyleName,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 1 THEN 1 END), 0) AS FirstPreferenceCount,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 2 THEN 1 END), 0) AS SecondPreferenceCount,
    COALESCE(SUM(CASE WHEN mp.PreferenceSeq = 3 THEN 1 END), 0) AS ThirdPreferenceCount
FROM Musical_Styles AS ms
LEFT JOIN Musical_Preferences AS mp
       ON ms.StyleID = mp.StyleID
GROUP BY
    ms.StyleID,
    ms.StyleName
ORDER BY
    ms.StyleID;