# Machine Downtime Analysis: Surgical Glove Dipping Lines

My first full data analytics project. I took a messy Excel downtime log from my internship and turned it into a PostgreSQL table and a 4-page Power BI dashboard.

I'm still learning, so this write-up also covers where I got stuck and how I fixed it. Honestly, that is where I learned the most.

**Tools:** Excel · Power Query · Power Pivot (DAX) · PostgreSQL (pgAdmin 4) · Power BI

![Overview page](images/01_overview.png)

---

## Why I built this

I have a manufacturing engineering background and I'm learning data analytics. In a factory, every minute a machine is stopped is lost output, so I wanted to practise on data I could actually understand: the downtime log from my internship at a surgical glove manufacturer.

I wanted to go through a whole project, from a raw file to a finished dashboard, instead of making charts from a dataset that was already clean.

## Questions I wanted to answer

1. Which production line loses the most time?
2. How much of the lost time was planned (cleaning, maintenance, changeovers) and how much was unplanned?
3. Which reasons add up to most of the downtime, and which could the team control?
4. For one line, what happened and when?

## About the data

| Item | Detail |
|---|---|
| Source | Downtime log from my internship (surgical glove dipping lines) |
| Size | 230 downtime incidents · 5 lines (Line A to Line E) · 32 days |
| Total lost time | 23,125 minutes (385.4 hours) |
| Main columns | line, shift, start and end time, minutes, downtime category, planned/unplanned, reason code, comment |

**Anonymisation:** I replaced the company name and the machine names (the lines are now Line A to Line E) and renamed column headers that contained the company name. The clean table does not include the `created_by` and `modified_by` columns because they could identify people.

## Tools and what I used them for

| Tool | What I used it for |
|---|---|
| Excel | Looking at the raw data, anonymising it, checking totals |
| Power Query | Cleaning and reshaping the data (empty columns, data types, shortening line names) |
| Power Pivot (Excel Data Model) | My first DAX measures, tested in Excel before moving to Power BI |
| PostgreSQL + pgAdmin 4 | Loading the CSV into a staging table, cleaning it with SQL, checking totals |
| Power BI Desktop | Connected to PostgreSQL (Import mode), DAX measures, 4-page dashboard, a small JSON colour theme |

## My workflow

```text
Raw Excel log
   │  anonymise and clean  (Excel, Power Query)
   ▼
CSV file
   │  load as text, then clean with SQL  (PostgreSQL, pgAdmin 4)
   ▼
machine_downtime table
   │  connect in Import mode
   ▼
Power BI: DAX measures → 4-page dashboard
```

**Honest note:** I ran every step by hand. If the data changes, I have to repeat the steps, so this is a workflow, not an automated pipeline. Learning to automate it is on my list.

## The KPIs in plain English

| KPI | What it means here | How I calculated it |
|---|---|---|
| Downtime rate | Share of available time a line was stopped | minutes lost ÷ available minutes |
| MTTR | How long it takes to recover from failures | total minutes ÷ number of incidents |
| MTBF | How frequently failures occur | (available minutes − minutes lost) ÷ incidents |
| Pareto | Which causes add up to most of the loss | reason groups sorted high to low, with a cumulative % line |

**My assumptions:** I assumed each line could run 24 hours a day for all 32 days, so available time is 46,080 minutes per line (32 × 24 × 60). I don't know the real production schedule, so downtime rate and MTBF are estimates. The log also doesn't separate waiting time from repair time, so my "MTTR" is really the average downtime per incident.

## Step by step

### 1. Anonymise and clean (Excel and Power Query)

- Renamed the machines to Line A to Line E and replaced company-specific words in the column headers.
- Removed columns that were completely empty.
- Fixed the date and time columns (Excel showed some of them as serial numbers like 45510).
- Loaded the table into Power Query so every cleaning step is recorded and repeatable.
- In Power BI's Power Query, renamed `resource` to `Machine` and shortened the line names ("Dipping NP Dip Line E" became "Line E"):

```text
// Power Query: Replace Values on the Machine column
Table.ReplaceValue(#"Renamed Columns", "Dipping NP Dip Line", "Line", Replacer.ReplaceText, {"Machine"})
```

### 2. Power Pivot: my first DAX measures

I wrote six measures in the Excel Data Model: Total Minutes, Total Incidents, Unplanned Minutes, Unplanned %, MTTR and Downtime Rate %. This is where I met my first DAX error:

```text
// Did not work: "Semantic Error ... 'Planned_Unplanned' cannot be determined"
Unplanned Minutes := CALCULATE( SUM([Minutes]), [Planned_Unplanned] = "Unplanned" )

// Worked: the table name goes in front of the column
Unplanned Minutes := CALCULATE( SUM('Sheet1 1'[minutes]), 'Sheet1 1'[planned_unplanned] = "Unplanned" )
```

What I learned: a measure has no "current row", so a column inside CALCULATE needs its table name.

### 3. PostgreSQL: staging table first, clean table second

My CSV import kept failing because the column types didn't match. So I loaded everything as text into a **staging table**, then built a clean table with proper data types using SQL.

<details>
<summary><b>SQL: staging table (all columns as TEXT)</b></summary>

```sql
CREATE TABLE machine_downtime_raw (
    machine TEXT, machine_name TEXT, medglove_shift_date TEXT, medglove_shift TEXT,
    start_date_time TEXT, start_date TEXT, start_time TEXT,
    end_date_time TEXT, end_date TEXT, end_time TEXT,
    minutes TEXT, downtime_duration TEXT, base_product TEXT,
    number_of_machines TEXT, total_machine_hrs TEXT, downtime_category TEXT,
    planned_unplanned TEXT, reason_code TEXT, reason_desc TEXT,
    comment_action_taken TEXT, created_by TEXT, created_date_time TEXT,
    modified_by TEXT, modified_date_time TEXT, planned_unplanned_2 TEXT
);
```

Import in pgAdmin 4: right-click the table → Import/Export Data → Import → format `csv`, delimiter `,`, encoding UTF8.

</details>

The import gave me 231 rows instead of 230 because the header row was loaded as data.

<details>
<summary><b>SQL: remove the header row, build the clean table, check the totals</b></summary>

```sql
-- The header row appears as data, so remove it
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

-- should match my Excel total (230 rows, 23,125 minutes)
SELECT COUNT(*), SUM(minutes) FROM machine_downtime;
```

</details>

<details>
<summary><b>SQL: looking at one line (drill-through query)</b></summary>

```sql
-- First: what are the line names called?
SELECT resource, COUNT(*) AS incidents, SUM(minutes) AS total_minutes
FROM machine_downtime
GROUP BY resource
ORDER BY total_minutes DESC;

-- I want to know every incident on one line, sort by longest first within each day
SELECT shift_date, shift, minutes, category, reason_code, comment
FROM machine_downtime
WHERE resource LIKE '%Line E'
ORDER BY shift_date, minutes DESC;
```

</details>

### 4. Power BI

- Connected with Get Data → PostgreSQL database (server `localhost:3996`, which is my port, in **Import** mode) and loaded only the clean `machine_downtime` table, not the staging table.
- Wrote DAX measures and two calculated columns.
- Built 4 pages with one colour code everywhere: **blue = planned, orange = unplanned**.

<details>
<summary><b>DAX: measures</b></summary>

```text
-- Number versions (used in calculations). Percent measures are formatted as Percentage.
Total Minutes = SUM('public machine_downtime'[minutes])

Total Incidents = COUNTROWS('public machine_downtime')

Unplanned Minutes =
CALCULATE(
    SUM('public machine_downtime'[minutes]),
    'public machine_downtime'[planned_type] = "Unplanned"
)

Unplanned % = DIVIDE([Unplanned Minutes], [Total Minutes])

MTTR Num = DIVIDE([Total Minutes], [Total Incidents])

-- 46080 = 32 days x 24 hours x 60 minutes, for ONE line
Downtime Rate % =
DIVIDE(
    [Total Minutes],
    46080 * DISTINCTCOUNT('public machine_downtime'[Machine])
)

MTBF Hrs =
DIVIDE(
    46080 * DISTINCTCOUNT('public machine_downtime'[Machine]) - [Total Minutes],
    [Total Incidents]
) / 60

-- Text versions, only for display on cards and tables
Total Downtime Hrs = FORMAT(DIVIDE([Total Minutes], 60), "0.0") & " hrs"
MTTR = FORMAT([MTTR Num], "0") & " min"
```

</details>

<details>
<summary><b>DAX: calculated columns (grouping the reason codes and the duration buckets)</b></summary>

```text
Reason Group =
VAR r = 'public machine_downtime'[reason_code]
RETURN SWITCH(TRUE(),
    LEFT(r,3) = "CIL", "CIL",
    LEFT(r,3) = "TPM", "TPM",
    LEFT(r,3) = "Eng", "Engineering",
    LEFT(r,7) = "Quality", "Quality",
    LEFT(r,5) = "Latex", "Latex blockage",
    LEFT(r,6) = "Former", "Former",
    LEFT(r,10) = "Changeover", "Changeover",
    r = "Start Up" || r = "Start Run", "Start up",
    LEFT(r,4) = "Test", "Test dip",
    LEFT(r,5) = "Clean", "Cleaning",
    LEFT(r,6) = "Adjust", "Adjustment",
    LEFT(r,8) = "Services" || LEFT(r,7) = "Priming" || LEFT(r,4) = "Dope" || LEFT(r,7) = "Coating", "Other",
    r)

Duration Category =
SWITCH(TRUE(),
    'public machine_downtime'[minutes] <= 30,  "1 Short (≤30 min)",
    'public machine_downtime'[minutes] <= 120, "2 Medium (31-120 min)",
    'public machine_downtime'[minutes] <= 480, "3 Long (2-8 hrs)",
    "4 Extended (>8 hrs)")
```

</details>

<details>
<summary><b>DAX: Pareto and drill-through measures</b></summary>

```text
Running % =
VAR CurrentMins = [Total Minutes]
VAR RunningMins =
    SUMX(
        FILTER(ALL('public machine_downtime'[Reason Group]), [Total Minutes] >= CurrentMins),
        [Total Minutes]
    )
VAR AllMins = CALCULATE([Total Minutes], ALL('public machine_downtime'[Reason Group]))
RETURN DIVIDE(RunningMins, AllMins)

80% Line = 0.8

Selected Line = SELECTEDVALUE('public machine_downtime'[Machine], "All lines")

MTTR vs All Lines =
VAR d = [MTTR Num] - CALCULATE([MTTR Num], ALL('public machine_downtime'[Machine]))
RETURN FORMAT(d, "+0;-0;0") & " min vs all lines"
```

</details>

## The dashboard (4 pages)
| Page | What it shows |
|---|---|
| Overview | Total downtime hours, incidents, unplanned %, line requiring attention, downtime by line, planned vs unplanned, key findings and recommended actions |
| By Machine | A KPI table per line (incidents, MTTR, MTBF, downtime rate, unplanned %) with colour rules, plus planned vs unplanned minutes and incidents by duration |
| Pareto | Downtime minutes by reason group with a cumulative % line and an 80% line |
| Drill-through | Right-click a line on the By Machine page to see its KPIs, minutes by reason group, minutes per day, incidents by duration and the full incident log |

![By Machine](images/02_by_machine.png)
![Pareto](images/03_pareto.png)
![Drill-through](images/04_drill_through.png)

## What the data showed
1. **385.4 hours were lost** (23,125 minutes) across 230 incidents in 32 days.
2. **Around half was unplanned:** 50.8% unplanned (11,745 min) and 49.2% planned (11,380 min).
3. **Line E is the priority.** It had 97 of the 230 incidents and 9,940 minutes (43% of all downtime). Its downtime rate was 21.6% and its MTBF about 6.2 hours (using my 24-hour assumption). 64.2% of its downtime was unplanned: latex scum and blockages, quality problems, engineering stops, long start-ups and unplanned changeovers.
4. **Line A had few incidents but long ones.** 22 incidents, the longest average stop (115 min) and 84.6% unplanned. Three long start-ups took about 1,140 of its 2,530 minutes.
5. **Line C had the lowest unplanned share** (22.8%).
6. **Planned stops are a big part of the loss.** CIL and TPM (planned cleaning and maintenance) are about 38% of all downtime.
7. **A few causes explain most of it.** The seven biggest of the 13 reason groups add up to just over 80% of downtime. The biggest unplanned groups are start-ups, engineering stops, quality problems, latex blockages and manpower, together about 40% of all downtime.
8. **Manpower** alone cost about 1,300 minutes (5.7%).

These are patterns in one month of data from one plant. The data shows what happened, not why.

## What I would suggest (my ideas, not tested)
1. Look at Line E first: its recurring latex scum, quality and engineering stops, and its long changeovers and start-ups.
2. Plan shift cover so lines are not stopped for manpower.
3. Add a routine to clear latex valves and strainers before they block.
4. Check how long planned stops (CIL, TPM, changeovers) are scheduled so several lines are not down at the same time. The worst single day lost 2,245 minutes, nearly all of it planned work (a colour change on Line E and TPM on Line C).
5. Look at the start-up steps on Line A (three start-ups took about 1,140 minutes).

The people on the factory floor will know much more about the real causes than I do.

## Problems I faced and how I fixed them
| Problem | What I found | How I fixed it |
|---|---|---|
| DAX "Semantic Error" in Power Pivot | I pasted the measure into a normal Excel cell, and my filter used a column without its table name | Created measures in the Power Pivot window and wrote `'Sheet1 1'[planned_unplanned]` |
| `relation "machine_downtime" already exists` | I had already run CREATE TABLE once | `DROP TABLE IF EXISTS`, then rebuilt it |
| CSV import kept failing | My table didn't match the CSV's 25 columns, and dates were `dd/mm/yyyy` | Staging table with all TEXT columns, then `TO_DATE` / `TO_TIMESTAMP` into a clean table |
| `invalid value "me" for "DD"` | The header row was loaded as data (231 rows, not 230). My first DELETE removed 0 rows. My best guess is a hidden character Excel adds to the start of a CSV UTF-8 file | Deleted the row using a different column |
| Drill-through query returned 0 rows | The names were "Dipping NP Dip Line E", not "Line E" | Listed the real names first, then used `LIKE '%Line E'` |
| Power BI would not connect | My PostgreSQL uses port 3996, not 5432, and DirectQuery was selected | `localhost:3996` and Import mode |
| DAX "cannot find table" | The table is called `public machine_downtime` (a space in the name) | Wrapped the name in single quotes and added measures one at a time |
| Downtime rate was about 50% | I divided by the minutes of one line | Multiplied by the number of lines with `DISTINCTCOUNT` |
| Pareto chart was unreadable | About 60 detailed reason codes, and the line was a count, not a cumulative % | Grouped the codes into 13 groups with `SWITCH` and wrote a Running % measure |
| Drill-through showed 8 incidents instead of 40 | Right-clicking the blue "Planned" part of a bar also passed "Planned" as a filter | Turned off "Keep all filters" on the drill-through page |
| Unplanned % showed 100% | A planned/unplanned slicer on that page had "Unplanned" selected | Removed the slicer |
| Dashboard looked messy | Overlapping visuals, default colours, long names | Exact sizes and positions, a JSON colour theme, shorter line names |

## What I learned
- A DAX measure has no "current row", so columns need their table name.
- Load messy data as text first (a staging table), then clean it with SQL.
- Look at the real values (`GROUP BY`, `SELECT DISTINCT`) before writing a filter.
- Check totals at every step. The total stayed at 23,125 minutes in Excel, SQL and Power BI.
- Grouping about 60 reason codes made the Pareto readable, but the grouping is my own judgement call.
- Using one colour code across pages (blue = planned, orange = unplanned) makes a dashboard much easier to read.

## Limitations
- Only 32 days from one plant, so I can't show long-term trends.
- Downtime rate and MTBF assume 24-hour availability.
- "MTTR" is average downtime per incident, not pure repair time.
- The reason groups are my own choice. A different grouping would change the Pareto.
- I used the planned/unplanned labels from the original log and did not check how they were chosen.
- This is descriptive analysis only. I did not do any statistical testing or outlier detection.
- Everything was done by hand, so there is no automatic refresh.
- I did not analyse the shift column.

## What I want to do next
- Outlier detection in SQL (for example z-scores on incident duration).
- Learn Python so I can automate the cleaning and re-run it on new data. I'm also interested in data engineering, so I want to learn how real pipelines work.
- Add a daily trend page and a shift analysis.
- Use real scheduled production hours for MTBF and downtime rate.

## Files in this repo
```text
machine-downtime-analysis/
├── README.md
├── data/      machine_downtime_anonymised.csv
├── sql/       staging table, clean table, drill-through queries
├── powerbi/   machine_downtime.pbix, DowntimeNavy.json (colour theme)
└── images/    dashboard screenshots
```

## About me

**Ainin Sofiya** · manufacturing engineering background, learning data analytics (Excel, SQL, Power BI, with Python next).
LinkedIn: [https://www.linkedin.com/in/aininsofiyag]

Feedback is very welcome. If you work in manufacturing or analytics and spot something I got wrong, feel free to correct me.
