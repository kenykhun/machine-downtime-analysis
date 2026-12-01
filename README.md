# Machine Downtime Analysis: Surgical Glove Dipping Lines

My first full data analytics project. I turned a messy downtime log from my internship into a PostgreSQL table and a 4-page Power BI dashboard. All names are anonymised.

![Overview](images/01_overview.png)

## The question

Which production lines lose the most time, and which losses could the team actually control?

## Data

230 downtime incidents · 5 lines (Line A to E) · 32 days · 23,125 minutes (385 hours) lost

## Tools

| Tool | Used for |
|---|---|
| Excel + Power Query | Cleaning and anonymising the raw data |
| Power Pivot (DAX) | My first measures |
| PostgreSQL (pgAdmin 4) | Loading the data and calculating KPIs with SQL |
| Power BI | DAX measures and a 4-page dashboard |

## What I found

| Finding | Number |
|---|---|
| Unplanned share of downtime | 50.8% |
| Share of all downtime from Line E | 43% (97 of 230 incidents) |
| Line E downtime rate | 21.6%, about 6 hours between failures |
| Planned cleaning and maintenance (CIL, TPM) | about 38% of downtime |
| Biggest unplanned causes | Start-ups, engineering stops, quality, latex blockages, manpower |

## Dashboard pages

| Page | Shows |
|---|---|
| Overview | Headline numbers, findings, recommended actions |
| By Machine | MTTR, MTBF, downtime rate and unplanned % per line |
| Pareto | Which reason groups add up to most of the loss |
| Drill-through | Right-click a line to see its detail and incident log |

![By Machine](images/02_by_machine.png)
![Pareto](images/03_pareto.png)

## Where I got stuck

- A DAX error that was just a missing table name.
- A CSV import that failed, so I loaded everything as text first and cleaned it with SQL.
- About 60 reason codes made the Pareto unreadable, so I grouped them into 13.

## Honest limits

- One month of data from one plant.
- MTBF and downtime rate assume the lines run 24 hours a day.
- I did every step by hand, so this is a workflow, not an automated pipeline.
- I haven't done outlier detection yet.

## Next

Outlier detection in SQL, then Python to automate the cleaning.

## Files

- `sql/`: all the SQL (clean table, KPIs, Pareto, drill-through)
- `powerbi/`: the dashboard and colour theme
- `images/`: screenshots

## About me

Ainin Sofiya · manufacturing engineering background, learning data analytics (Excel, SQL, Power BI, Python next). [https://www.linkedin.com/in/aininsofiyag]
