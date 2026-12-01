-- The header row appears as data, so I remove it
DELETE FROM machine_downtime_raw
WHERE medglove_shift_date = 'medglove_shift_date';

-- I clean the table with proper data types
CREATE TABLE machine_downtime AS
SELECT
    ROW_NUMBER() OVER ()                                          AS id,
    machine_name                                                  AS resource,
    TO_DATE(LEFT(medglove_shift_date, 10), 'DD/MM/YYYY')          AS shift_date,
    medglove_shift                                                AS shift,
    TO_TIMESTAMP(LEFT(start_date_time, 16), 'DD/MM/YYYY HH24:MI') AS start_datetime,
    TO_TIMESTAMP(LEFT(end_date_time, 16), 'DD/MM/YYYY HH24:MI')   AS end_datetime,
    TO_DATE(LEFT(start_date_time, 10), 'DD/MM/YYYY')              AS date_only,
    ROUND(minutes::NUMERIC)::INTEGER                              AS minutes,
    downtime_category                                             AS category,
    planned_unplanned                                             AS planned_type,
    reason_code,
    comment_action_taken                                          AS comment
FROM machine_downtime_raw;

-- Check: should match my Excel total (230 rows, 23,125 minutes)
SELECT COUNT(*), SUM(minutes) FROM machine_downtime;
