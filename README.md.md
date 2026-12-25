# E-Commerce Sales & Delivery Analysis (Olist)

End-to-end data analysis of about 100,000 Brazilian e-commerce orders using **MySQL, Python (pandas, NumPy, SciPy) and Power BI**.
The goal: find where revenue comes from, why deliveries run late, and how late delivery affects customer reviews.

![Dashboard - Executive Summary](powerbi/screenshots/page1_executive_summary.png)

## Business questions

1. How do revenue and order volume trend over time?
2. Which categories and states matter most, and which carry the highest shipping cost?
3. What share of orders arrive late, and how much does it hurt review scores?
4. How many customers buy again, and which customer segments are most valuable?
5. Which states and sellers drive late deliveries?

## Dataset

[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), 9 relational CSV files covering orders, items, payments, reviews, customers, products and sellers, Sep 2016 to Aug 2018.
Raw files are not included in this repository; download them from Kaggle.

## Tools and workflow

| Stage | Tool | What was done |
| --- | --- | --- |
| Load | Python + SQLAlchemy | Loaded 8 CSV files into MySQL with row-count checks |
| Analyse | MySQL | CTEs and window functions (LAG, RANK, NTILE) for revenue growth, category ranking, RFM, state and seller delivery performance |
| Clean + explore | Python (pandas, NumPy, SciPy) | Handled missing values, duplicate grain, feature engineering, EDA, Mann-Whitney test |
| Visualise | Power BI | Star-style model, DAX measures, 3-page interactive dashboard |

## Key findings

- **96,470 delivered orders; 6.77% arrived late** (delivered at least one full day after the estimate).
- **Late delivery hurts reviews.** Average score is **4.29 on time vs 2.27 late**; the median is 5 vs 1 (Mann-Whitney test, p < 0.001).
- **Late rates are highest in the Northeast:** AL 21.4%, MA 17.4%, SE 15.2%, against a 6.8% average. RJ combines a high rate (12.1%) with high volume, and SP has the most late orders overall because of its size.
- **Shipping cost varies a lot by category:** furniture_decor (23.7%) and housewares (23.2%) spend the most on freight relative to price; watches_gifts the least (8.4%).
- **Revenue grew steadily through 2017** and held at a similar level through 2018 (total item revenue R$13.22M).
- **Only about 3% of customers buy again.** RFM segmentation shows 5,851 "Champions" bringing about R$2.13M in revenue.

## Recommendations

1. Set longer, more realistic delivery estimates for Northeast states, and review carrier options in RJ first, where a high rate and high volume combine.
2. Treat on-time delivery as the main lever for ratings, and alert on orders at risk of delay.
3. Review shipping pricing or free-shipping thresholds for bulky home categories.
4. Build post-purchase retention campaigns, targeting Champions and At-risk customers.
5. Add a seller scorecard and review sellers with persistently high late rates.

## Data cleaning decisions and challenges

- **Join duplication:** payments and reviews have several rows per order, so joining them directly inflated revenue. Fixed by aggregating each to one row per order first, and asserting `order_id` is unique after joins.
- **Customer identity:** `customer_id` changes per order, so repeat purchases were invisible until I switched to `customer_unique_id`.
- **Missing data:** orders without delivery dates were excluded from delivery analysis only; 646 missing review scores were left as missing, not imputed.
- **Definition mismatch:** SQL (exact timestamp) showed 8.11% late, while Python and Power BI (full days) showed 6.77%. I traced the gap to the definition of "late", chose the full-day rule, and aligned all three tools.
- **Partial months** at the start and end of the data produced extreme growth percentages and were flagged in the trend analysis.
- **Outliers:** delivery times were capped at the 99th percentile for charts only; raw values were kept.

## Limitations

- No cost or margin data, so freight share is used as a proxy, not profit.
- Reviews are voluntary and may be biased.
- Delay and low scores move together, but this does not prove delay alone causes low scores.
- The data covers about two years.

## Repository structure

```text
sql/          load_to_mysql.py, analysis_queries.sql
notebooks/    01_cleaning_eda.ipynb
powerbi/      dashboard.pbix, screenshots/
README.md
```

## How to run

1. Download the dataset from Kaggle and place the CSVs in a `data/` folder.
2. Create a MySQL database named `olist` and run `sql/load_to_mysql.py` (set your own password in the script).
3. Run `notebooks/01_cleaning_eda.ipynb` to clean the data and export `clean_orders.csv` and `items_clean.csv`.
4. Run the queries in `sql/analysis_queries.sql`.
5. Open `powerbi/dashboard.pbix` and point the data source to your exported CSV files.

## Next steps

- Add seller-to-customer distance to explain regional delays.
- Build a model that predicts orders at risk of late delivery.
- Automate the refresh with a scheduled pipeline.
