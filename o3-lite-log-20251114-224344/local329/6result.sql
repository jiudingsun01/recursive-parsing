SELECT COUNT(DISTINCT f1.session) AS sessions_count
FROM   form_log AS f1
JOIN   form_log AS f2
       ON f1.session = f2.session
WHERE  f1.path = '/regist/input'
  AND  f2.path = '/regist/confirm'
  AND  datetime(f1.stamp) < datetime(f2.stamp);