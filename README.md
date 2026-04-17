# Olist E-Commerce Customer Analytics
### End-to-End SQL · Python · Power BI Project

![Status](https://img.shields.io/badge/Status-Complete-brightgreen)
![SQL](https://img.shields.io/badge/SQL-MySQL-blue)
![Python](https://img.shields.io/badge/Python-Pandas%20%7C%20Seaborn-orange)
![BI](https://img.shields.io/badge/BI-Power%20BI-yellow)

---

## Project Summary

Olist is Brazil's largest e-commerce marketplace. This project performs a full-stack customer analytics build on **99,441 real orders** across 2016–2018, uncovering a structural retention crisis that costs the business millions in lifetime value every year.

**Core finding:** Despite a 97% order fulfillment rate, only **3.12% of customers ever place a second order**. The business is excellent at acquisition and operations — and failing entirely at retention.

Every analytical layer of this project — SQL segmentation, cohort tracking, funnel analysis, seller ranking, and repeat purchase measurement — points to the same conclusion.

---

## Tech Stack

| Layer | Tools |
|---|---|
| Database | MySQL 8.0 |
| Data Loading | Python · Pandas · SQLAlchemy · PyMySQL |
| SQL Analysis | MySQL Workbench · CTEs · Window Functions |
| Python EDA | Jupyter Notebook · Pandas · Seaborn · Matplotlib |
| Dashboard | Power BI Desktop |
| Version Control | Git · GitHub |

---

## Dataset

**Source:** [Olist Brazilian E-Commerce Dataset — Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

| Table | Rows | Description |
|---|---|---|
| orders | 99,441 | Order lifecycle and timestamps |
| order_items | 112,650 | Products, sellers, prices per order |
| customers | 96,096 | Customer IDs and location |
| order_payments | 103,886 | Payment values and types |
| order_reviews | 99,224 | Review scores and comments |
| products | 32,951 | Product categories and dimensions |
| sellers | 3,095 | Seller location data |

---

## Project Architecture

```
Raw CSVs (Kaggle)
       │
       ▼
MySQL Schema (olist_analytics)
  ├── Controlled data types
  ├── Primary + Foreign keys
  └── Python load via SQLAlchemy
       │
       ▼
SQL Analysis Layer (5 Modules → 5 VIEWs)
  ├── Module 1: RFM Segmentation
  ├── Module 2: Cohort Retention
  ├── Module 3: Funnel Analysis
  ├── Module 4: Seller Ranking
  └── Module 5: Repeat Purchase Rate
       │
       ▼
Python EDA Layer (Jupyter Notebook)
  ├── MySQL → DataFrame via SQLAlchemy
  ├── Distribution analysis
  ├── Cohort heatmap pivot
  └── Segment comparison plots
       │
       ▼
Power BI Dashboard
  └── 1-page executive dashboard · 5 visuals
```

---

## SQL Modules

### Module 1 — RFM Segmentation

 
**View:** `rfm_model`

RFM (Recency, Frequency, Monetary) segments all 96,096 customers into four behavioral tiers using NTILE window functions.

**Key design decisions:**
- Frequency dropped from scoring — 96.88% of customers have frequency = 1, making NTILE meaningless on this dimension. Manual thresholds or exclusion is more honest than arbitrary bucket assignment.
- Reference date set to `MAX(order_purchase_timestamp)` = 2018-10-17 to handle historical dataset correctly.
- Scoring: R and M each scored 1–5 via NTILE(5). High score = good (low recency days, high spend).

**SQL techniques:** Multi-level CTEs · NTILE() window function · CROSS JOIN single-row CTE · DATEDIFF · CASE WHEN segmentation

**Segment Results:**

| Segment | Customers | % of Total | Description |
|---|---|---|---|
| Churned | 35,065 | 36.5% | Low recency, low monetary |
| Newcomers | 22,592 | 23.5% | High recency, low monetary |
| Sleeping Giants | 22,592 | 23.5% | Low recency, high monetary |
| Loyalists | 15,846 | 16.5% | High recency, high monetary |

**Insight:** 60% of customers are either Churned or Sleeping Giants — both groups have already spent money on the platform and gone silent. Sleeping Giants represent the highest-value reactivation opportunity.

---

### Module 2 — Cohort Retention


**View:** `cohort_retention_view`

Tracks monthly retention of every customer cohort from their first order month through all subsequent months.

**SQL techniques:** DATE_FORMAT · TIMESTAMPDIFF · STR_TO_DATE · CONCAT · FIRST_VALUE() window function · Multi-table CTE chain (4 CTEs) · Long-to-wide pivot logic

**Insight:** Across every single cohort from September 2016 onwards, retention drops from 100% at month 0 to below 1% at month 1. This is not a seasonal problem — it is structural. The platform loses virtually all customers immediately after their first order.

---

### Module 3 — Funnel Analysis


**View:** `funnel_analysis_view`

Maps all 8 order statuses in the dataset to a sequential funnel, calculating order counts and percentage of total at each stage.

**SQL techniques:** CTE · Subquery for grand total · CASE WHEN stage ordering · ORDER BY derived column

| Stage | Orders | % of Total |
|---|---|---|
| created | 5 | 0.01% |
| approved | 2 | 0.00% |
| invoiced | 314 | 0.32% |
| processing | 301 | 0.30% |
| shipped | 1,107 | 1.11% |
| delivered | 96,478 | 97.02% |
| canceled | 625 | 0.63% |
| unavailable | 609 | 0.61% |

**Insight:** Olist's operational funnel is extremely healthy — 97% of orders reach the customer. The business problem is not fulfillment or drop-off. It is entirely a post-delivery retention failure.

---

### Module 4 — Seller Ranking

 
**View:** `seller_ranking_view`

Ranks all 3,090 sellers across three dimensions — GMV, order volume, and average review score — then combines them into a composite performance score.

**SQL techniques:** RANK() window function · Multi-metric ranking · Arithmetic composite scoring · JOIN across order_items and order_reviews

**Insight:** No seller achieves rank 1 across all three metrics simultaneously — the best composite score is 369 out of a maximum of 3,090. GMV is reasonably distributed across top sellers (top seller: ~230K, 10th seller: ~130K), indicating no unhealthy single-seller dependency.

---

### Module 5 — Repeat Purchase Rate

 
**View:** `repeat_purchase_view`

Calculates the percentage of unique customers who placed more than one order, using `customer_unique_id` to correctly identify true repeat customers (Olist assigns different `customer_id` values to the same physical customer across orders).

**SQL techniques:** HAVING with aggregate filtering · Subquery for total · customer_unique_id vs customer_id distinction

| Metric | Value |
|---|---|
| Total customers | 96,096 |
| Repeat customers | 2,997 |
| Repeat purchase rate | **3.12%** |

**Insight:** Only 3 in every 100 customers ever return to Olist. This single number quantifies the scale of the retention problem identified across all other modules.

---

## Python EDA

**File:** `olist_eda.ipynb`

**Connection method:** SQLAlchemy engine pulling directly from MySQL VIEWs into Pandas DataFrames — no CSV intermediary for analysis.

**5 analytical charts produced:**

**1. RFM Segment Monetary Boxplot**
Sleeping Giants have the most extreme monetary outliers (up to 14K BRL). Some customers in this segment spent enormous amounts and then completely disappeared — the highest-value reactivation targets in the dataset.

**2. Cohort Retention Heatmap**
Pivoted cohort_retention_view from long to wide format using `pivot_table()`. The heatmap visually confirms what SQL proved numerically — month 0 is bright across all cohorts, then drops to near-black darkness immediately. The retention cliff is structural and consistent since 2016.

**3. Funnel Bar Chart**
Horizontal bar chart of order stages sorted by `stage_order`. The delivered bar dwarfs all others visually — immediately communicates that operational health is not the problem.

**4. Top 10 Sellers by GMV**
Sorted bar chart of the 10 highest-revenue sellers. Revenue distribution among top sellers is gradual, not cliff-like — no single seller dominates dangerously.

**5. Repeat vs One-Time Customer Comparison**
Customers labeled as Repeat (frequency > 1) or One-Timer using `np.where()`. Boxplot comparison shows repeat customers have consistently higher median spend despite one-timers having more extreme outliers. Acquiring a repeat customer generates more sustainable value than a high-spending one-time buyer.

---

## Power BI Dashboard

**File:** `Olist_Dashboard.pbix`

Single-page executive dashboard titled **"Olist E-Commerce — Customer Retention Analysis"**


```

The 3.12% KPI card is positioned top-center — the first number a stakeholder sees immediately signals that something is wrong, before they read a single chart.

---

## Key Business Insights

1. **Retention is the only problem.** Olist's fulfillment rate (97%) and operational funnel are excellent. Every single analytical angle confirms the issue is post-purchase — customers leave after their first order and never come back.

2. **3.12% repeat rate is the headline number.** Industry benchmark for healthy e-commerce is 20–30% repeat purchase rate. Olist operates at 1/10th of that.

3. **Sleeping Giants are the biggest opportunity.** 22,592 customers — 23.5% of the base — have proven they can spend significantly (high monetary score) but have gone completely inactive. Targeted reactivation campaigns for this segment have the highest expected ROI.

4. **Cohort retention is broken at month 1, not later.** Customers aren't gradually drifting away — they're leaving immediately. This rules out engagement decay and points to a fundamental first-experience or post-purchase communication failure.

5. **Seller quality is distributed, not concentrated.** No dependency risk from a single dominant seller. Revenue is spread across the top 10 sellers fairly evenly.

---

## Repository Structure



---

## How to Reproduce

**1. Download the dataset**
```
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
```

**2. Set up the database**
```sql
CREATE DATABASE olist_analytics;
USE olist_analytics;
-- Run olist_database_schema.sql
```

**3. Load the data**
```bash
pip3 install pandas sqlalchemy pymysql
# Update credentials in load_olist.py
python3 load_olist.py
```

**4. Run SQL modules**
Run each module file in order in MySQL Workbench. Each ends with a `CREATE VIEW` statement.

**5. Run EDA notebook**
```bash
jupyter notebook olist_eda.ipynb
```
Update the SQLAlchemy connection string with your MySQL credentials.

**6. Open the dashboard**
Open `Olist_Dashboard.pbix` in Power BI Desktop. Reconnect data sources to your local CSVs if needed.

---

## What I Learned

- Designing a SQL-first analytics architecture where Python validates rather than discovers
- Why NTILE is inappropriate for low-cardinality columns and how to make that call analytically
- Building cohort retention grids using TIMESTAMPDIFF and FIRST_VALUE window functions
- The difference between customer_id and customer_unique_id in Olist's schema — and why it matters for accuracy
- Connecting Python to MySQL via SQLAlchemy for programmatic analysis on saved VIEWs
- Pivoting long-format SQL output into wide-format for heatmap visualization

---

*Built as part of a consulting-grade DA portfolio. Dataset sourced from Kaggle — Olist Brazilian E-Commerce Public Dataset.*
