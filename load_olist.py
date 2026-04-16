import pandas as pd
from sqlalchemy import create_engine


USER = "root"
PASSWORD = "yourpassword"
HOST = "localhost"
DB = "olist_analytics"

engine = create_engine(f"mysql+pymysql://{USER}:{PASSWORD}@{HOST}/{DB}")


files = {
    "olist_customers_dataset.csv": "customers",
    "olist_orders_dataset.csv": "orders",
    "olist_order_items_dataset.csv": "order_items",
    "olist_order_payments_dataset.csv": "order_payments",
    "olist_order_reviews_dataset.csv": "order_reviews",
    "olist_products_dataset.csv": "products",
    "olist_sellers_dataset.csv": "sellers",
}


DATA_PATH = "/Users/dhruvtiwari/Desktop/olist E-commerce/olist dataset/"  # update this

for filename, table in files.items():
    print(f"Loading {filename} → {table}...")
    df = pd.read_csv(DATA_PATH + filename)
    df.to_sql(table, con=engine, if_exists="append", index=False)
    print(f"  Done. {len(df)} rows loaded.")

print("\nAll tables loaded.")