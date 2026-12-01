-- First: what are the line names called?
SELECT resource, COUNT(*) AS incidents, SUM(minutes) AS total_minutes
FROM machine_downtime
GROUP BY resource
ORDER BY total_minutes DESC;

-- Then: I want to know every incident on one line, sort by longest first within each day
SELECT shift_date, shift, minutes, category, reason_code, comment
FROM machine_downtime
WHERE resource LIKE '%Line E'
ORDER BY shift_date, minutes DESC;
