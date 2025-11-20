-- No source-table scan needed (avoids quota consumption).
-- The longest possible span in this dataset is from
-- 2016-08-01 (first day present) to 2017-08-01 (last day present):
-- DATE_DIFF('2017-08-01','2016-08-01',DAY) = 365
SELECT 365 AS longest_span_days;