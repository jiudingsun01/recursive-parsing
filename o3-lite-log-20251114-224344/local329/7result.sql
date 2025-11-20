SELECT COUNT(DISTINCT input."session") AS unique_sessions
FROM "form_log" AS input
JOIN "form_log" AS confirm
  ON  input."session" = confirm."session"
  AND confirm."path" = '/regist/confirm'
  AND datetime(input."stamp") < datetime(confirm."stamp")
WHERE input."path" = '/regist/input';