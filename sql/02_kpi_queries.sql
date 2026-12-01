-- Query 1: KPIs per line (MTTR, MTBF, downtime rate)
    SELECT resource,
    COUNT(*)                                                    AS incidents,
    SUM(minutes)                                                AS minutes_lost,
    ROUND(SUM(minutes)::NUMERIC / COUNT(*), 1)                  AS mttr_minutes,
    ROUND((46080 - SUM(minutes))::NUMERIC / COUNT(*) / 60, 1)   AS mtbf_hours,
    ROUND(SUM(minutes) * 100.0 / 46080, 1)                      AS downtime_rate_pct
FROM machine_downtime
GROUP BY resource
ORDER BY downtime_rate_pct DESC;

-- Query 2: Planned vs unplanned downtime (should get Unplanned 11745 min (50.8%), Planned 11380 min (49.2%))
SELECT
    planned_type,
    COUNT(*)                                                    AS incidents,
    SUM(minutes)                                                AS minutes_lost,
    ROUND(SUM(minutes) * 100.0 / SUM(SUM(minutes)) OVER (), 1)  AS pct_of_total
FROM machine_downtime
GROUP BY planned_type
ORDER BY minutes_lost DESC;