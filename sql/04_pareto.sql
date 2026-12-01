-- Machine Downtime Analysis: Pareto of downtime by reason group
-- Groups the 60 detailed reason codes into 13 groups, using the same rules as the Reason Group column in Power BI.

-- Step 1: View that adds a reason_group column
CREATE OR REPLACE VIEW downtime_grouped AS
SELECT
    *,
    CASE
        WHEN reason_code ILIKE 'CIL%'         THEN 'CIL'
        WHEN reason_code ILIKE 'TPM%'         THEN 'TPM'
        WHEN reason_code ILIKE 'Eng%'         THEN 'Engineering'
        WHEN reason_code ILIKE 'Quality%'     THEN 'Quality'
        WHEN reason_code ILIKE 'Latex%'       THEN 'Latex blockage'
        WHEN reason_code ILIKE 'Former%'      THEN 'Former'
        WHEN reason_code ILIKE 'Changeover%'  THEN 'Changeover'
        WHEN reason_code ILIKE 'Start Up'
          OR reason_code ILIKE 'Start Run'    THEN 'Start up'
        WHEN reason_code ILIKE 'Test%'        THEN 'Test dip'
        WHEN reason_code ILIKE 'Clean%'       THEN 'Cleaning'
        WHEN reason_code ILIKE 'Adjust%'      THEN 'Adjustment'
        WHEN reason_code ILIKE 'Services%'
          OR reason_code ILIKE 'Priming%'
          OR reason_code ILIKE 'Dope%'
          OR reason_code ILIKE 'Coating%'     THEN 'Other'
        ELSE reason_code                      -- e.g. Manpower keeps its own name
    END AS reason_group
FROM machine_downtime;


-- Step 2: Check the grouping (the total must still be 23125)
SELECT COUNT(DISTINCT reason_group) AS groups, SUM(minutes) AS total_minutes
FROM downtime_grouped;


-- Query 1: Pareto, all downtime
WITH totals AS (
    SELECT
        reason_group,
        COUNT(*)     AS incidents,
        SUM(minutes) AS minutes_lost
    FROM downtime_grouped
    GROUP BY reason_group
),
ranked AS (
    SELECT
        reason_group,
        incidents,
        minutes_lost,
        SUM(minutes_lost) OVER (ORDER BY minutes_lost DESC, reason_group) AS running_minutes,
        SUM(minutes_lost) OVER ()                                         AS all_minutes
    FROM totals
)
SELECT
    reason_group,
    incidents,
    minutes_lost,
    ROUND(minutes_lost * 100.0 / all_minutes, 1)    AS pct_of_total,
    ROUND(running_minutes * 100.0 / all_minutes, 1) AS cumulative_pct,
    CASE
        WHEN (running_minutes - minutes_lost) * 100.0 / all_minutes < 80
        THEN 'Top 80%' ELSE 'Tail 20%'
    END AS pareto_group
FROM ranked
ORDER BY minutes_lost DESC, reason_group;


-- Query 2: Pareto, unplanned downtime only 
WITH totals AS (
    SELECT
        reason_group,
        COUNT(*)     AS incidents,
        SUM(minutes) AS minutes_lost
    FROM downtime_grouped
    WHERE planned_type = 'Unplanned'
    GROUP BY reason_group
),
ranked AS (
    SELECT
        reason_group,
        incidents,
        minutes_lost,
        SUM(minutes_lost) OVER (ORDER BY minutes_lost DESC, reason_group) AS running_minutes,
        SUM(minutes_lost) OVER ()                                         AS all_minutes
    FROM totals
)
SELECT
    reason_group,
    incidents,
    minutes_lost,
    ROUND(minutes_lost * 100.0 / all_minutes, 1)    AS pct_of_unplanned,
    ROUND(running_minutes * 100.0 / all_minutes, 1) AS cumulative_pct
FROM ranked
ORDER BY minutes_lost DESC, reason_group;