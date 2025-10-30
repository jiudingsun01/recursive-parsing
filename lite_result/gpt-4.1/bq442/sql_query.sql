SELECT
  SendingTime,
  TargetCompID,
  SenderCompID,
  Symbol,
  Quantity,
  OrderID,
  TransactTime,
  StrikePrice,
  LastPx,
  MaturityDate,
  TradeReportID,
  TradeDate,
  CFICode,
  Sides
FROM
  `bigquery-public-data.cymbal_investments.trade_capture_report`
ORDER BY
  LastPx DESC
LIMIT 6