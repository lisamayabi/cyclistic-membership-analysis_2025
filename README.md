# Cyclistic | Converting Casual Riders into Annual Members

**Mayabi L.** | Chicago, Illinois | January–December 2025

[Interactive Dashboard](https://public.tableau.com/app/profile/maia.maiabee/viz/Cyclistic_2025_17983335355130/CyclisticRiderBehaviour) · [Analytical Report](Cyclistic-Membership-Analysis.pdf) · [Executive Presentation](Cyclistic-Executive-Presentation.pdf) · [SQL Queries](SQL/)

## Business Context

Cyclistic is a fictional Chicago-based bike-sharing company offering single rides, day passes and annual memberships.

Following an internal financial assessment identifying annual members as the more profitable customer segment, management is exploring opportunities to convert existing casual riders into annual members.

## Business Objective

Identify differences in riding behaviour between casual riders and annual members and develop evidence-based marketing recommendations to support profitable membership growth.

## Key Findings

The analysis covered 5,405,569 journeys recorded throughout 2025.

| Metric | Casual riders | Annual members |
|---|---:|---:|
| Total journeys | 1,920,455 | 3,485,114 |
| Share of total journeys | 35.53% | 64.47% |
| Average journey duration | 23.51 min | 12.57 min |
| Median journey duration | 11.92 min | 8.74 min |
| Electric bike usage | 64.97% | 63.41% |
| Round trips | 5.56% | 1.49% |

- Summer accounted for 47.54% of casual journeys, compared with 35.96% of annual member journeys.
- Saturday was the busiest day for casual riders, accounting for 20.65% of their journeys.
- Afternoon and evening journeys represented 68.48% of casual activity.
- The three busiest casual departure stations collectively recorded 81,134 journeys.

## Strategic Recommendations

### 1. Launch a summer membership pilot

Concentrate promotional activity during peak casual riding periods, prioritising afternoon and evening engagement.

### 2. Introduce location-based marketing

Test station-specific membership promotions at DuSable Lake Shore Dr & Monroe St, Navy Pier and Streeter Dr & Grand Ave.

### 3. Evaluate personalised fare comparisons

Using additional customer billing data, assess whether personalised membership cost comparisons encourage conversion while protecting profitability.

## Commercial Considerations

Increased membership conversions may reduce revenue from high-spending casual riders through revenue cannibalisation.

The proposed campaign should therefore be evaluated against both incremental membership conversions and profitability, using a control group to assess campaign effectiveness.

## Analytical Approach

The project followed the six phases of the Google Data Analytics framework.

| Phase | Application |
|---|---|
| Ask | Defined the business problem and analytical questions. |
| Prepare | Assessed data credibility, structure and completeness. |
| Process | Validated records, investigated negative journey durations associated with daylight saving time (DST), corrected affected records and engineered analytical features. |
| Analyse | Compared behavioural, temporal and geographical riding patterns. |
| Share | Developed an interactive dashboard, analytical report and executive presentation. |
| Act | Proposed a summer marketing pilot and evaluation framework. |

### Data Quality Investigation

During data validation, 29 journeys were identified with negative durations. Further investigation revealed that all affected journeys occurred on 2 November 2025, during the repeated 1 am hour associated with the end of daylight saving time (DST).

A targeted 60-minute adjustment was applied to the affected journey durations. Each corrected record was flagged to maintain traceability, and subsequent validation confirmed that no negative durations remained.

The adjusted durations remain estimates because the original timestamps do not contain time-zone offsets.

## Tools

- **Excel** — Initial data inspection and quality assessment.
- **PostgreSQL** — Data consolidation, validation, cleaning, feature engineering and analysis.
- **Tableau** — Interactive visualisation and geographical analysis.
- **Canva** — Executive presentation.

## Data Limitations

- Journey counts do not represent unique customers.
- Missing station information limits geographical and journey-type analysis.
- Customer expenditure, individual riding frequency and profitability cannot be established from the available dataset.
- Journeys lasting less than one minute were excluded from the final analysis.

## Data Source

[Divvy Historical Trip Data](https://divvy-tripdata.s3.amazonaws.com/index.html)

The analysis uses publicly available Chicago bike-share records from January to December 2025.

---

Completed as part of the Google Data Analytics Professional Certificate capstone.
