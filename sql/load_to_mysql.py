import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

DATA = "C:/Users/AARVI/dataset/"      # change to the folder with your CSV files

url = URL.create(
    "mysql+pymysql",
    username="root",
    password="YOUR_PASSWORD",         # put your own password here only on your laptop
    host="localhost",
    database="olist",
)
engine = create_engine(url)

# table name in MySQL -> (csv file, date columns to parse)
tables = {
    "orders": ("orders.csv",
               ["order_purchase_timestamp", "order_approved_at",
                "order_delivered_carrier_date", "order_delivered_customer_date",
                "order_estimated_delivery_date"]),
    "order_items": ("order_items.csv", ["shipping_limit_date"]),
    "payments": ("order_payments.csv", []),
    "reviews": ("order_reviews.csv",
                ["review_creation_date", "review_answer_timestamp"]),
    "customers": ("customers.csv", []),
    "products": ("products.csv", []),
    "sellers": ("sellers.csv", []),
    "category_translation": ("product_category_name_translation.csv", []),
}

for table, (file, dates) in tables.items():
    df = pd.read_csv(DATA + file, parse_dates=dates, encoding="utf-8")
    with engine.begin() as conn:
        conn.execute(text(f"DROP TABLE IF EXISTS {table}"))   # start clean, no duplicates
    chunk = 5000
    for start in range(0, len(df), chunk):
        df.iloc[start:start + chunk].to_sql(table, engine, if_exists="append", index=False)
    with engine.connect() as conn:
        n = conn.execute(text(f"SELECT COUNT(*) FROM {table}")).scalar()
    status = "OK" if n == len(df) else "MISMATCH"
    print(f"{table:22} file={len(df):>7}  mysql={n:>7}  {status}")