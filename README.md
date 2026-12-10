# Olist E-Commerce Analytics — PostgreSQL & Power BI

An end-to-end analytics project built on the [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): a normalized PostgreSQL database, a set of exploratory SQL queries, and an interactive four-page Power BI dashboard connected to the database.

![Dashboard preview](docs/screenshots/Samir's Project-0002.jpg)

## Overview

This project walks through a complete analyst workflow on a real, messy e-commerce dataset covering ~100,000 orders placed on the Olist marketplace in Brazil between 2016 and 2018:

1. **Design and populate a relational database** in PostgreSQL from nine raw CSV files, with enforced primary keys and foreign keys.
2. **Write and answer 14 SQL business questions**, from simple totals to multi-table joins and rankings.
3. **Build a four-page Power BI dashboard** connected to PostgreSQL (Import mode, refreshable from the database), with every metric defined once as a DAX measure.

## Key Findings

| Metric | Value |
|---|---|
| Total product sales | 13.59M BRL |
| Total orders | 99,441 |
| Unique customers | ~96,000 |
| Average order value | 136.68 BRL |
| Repeat customers | ~3,000 (~3% of customers) |
| Average review score | 4.09 / 5 |
| Average delivery time | 12.5 days |
| Orders delivered late | ~8,000 (~8%) |
| Dominant payment method | Credit card (78.3% of payment value) |

The most actionable finding: **only ~3% of customers ever place a second order**, despite strong overall sales volume — suggesting retention, not acquisition, is the clearer growth lever. Sales are also heavily concentrated in a handful of product categories and in one state (São Paulo, roughly 40% of unique customers), and late deliveries measurably correlate with lower review scores.

## Tech Stack

- **PostgreSQL 19** — relational database
- **pgAdmin 4** — database administration and SQL execution
- **Power BI Desktop** — dashboard, data modeling, and DAX measures
- **dbdiagram.io** — entity-relationship diagram generation

## Repository Structure

```
├── README.md
├── sql/
│   └── Project queries.sql   # Schema, imports, and all 14 practice queries with results
├── dashboard/
│   └── Samir's Project.pbix                     # Power BI report (4 pages)
├── diagrams/
│   └── Project ERD.svg                   # Entity-relationship diagram
├── report/
│   └── Project Report.docx   # Full written project report
├── presentation/
│   └── Project Presentation.pptx                  # Findings presentation
└── docs/
    └── screenshots/                              # Dashboard page screenshots
```

## Database Schema

Nine tables, built from the nine Olist CSV files:

| Table | Primary Key | Notes |
|---|---|---|
| `category_translation` | `product_category_name` | Portuguese → English category lookup |
| `customers` | `customer_id` | `customer_unique_id` identifies the same real shopper across orders |
| `sellers` | `seller_id` | |
| `products` | `product_id` | FK → `category_translation` |
| `orders` | `order_id` | FK → `customers`; five lifecycle timestamp columns |
| `order_items` | `(order_id, order_item_id)` | Composite key; FK → `orders`, `products`, `sellers` |
| `order_payments` | `(order_id, payment_sequential)` | Composite key; FK → `orders` |
| `order_reviews` | — | FK → `orders`; `review_id` is not unique, so no primary key |
| `geolocation` | — | No FK; ~1M repeated zip-prefix rows, not joined directly to customers/sellers |

Full diagram: [`diagrams/olist_database_erd.svg`](diagrams/olist_database_erd.svg)

## Setup

1. **Create the database**
   ```sql
   CREATE DATABASE ecommerce_analytics;
   ```
2. **Run the schema + import script** with `psql`, from the folder containing the Olist CSV files (`\copy` is a `psql` command and does not work in pgAdmin's Query Tool):
   ```
   psql -d ecommerce_analytics -f path/to/olist_postgresql_setup_and_queries.sql
   ```
   This creates all 9 tables, imports the CSVs via `\copy` (adjust file names/paths to match your local Olist dataset download), and includes a data-quality fix for two product categories (`pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`) missing from the official translation file.
3. **Verify the import** — row counts are checked against expected totals in Section 3 of the script.
4. **Connect Power BI** — open `dashboard/olist_dashboard.pbix`, or connect fresh via Get Data → PostgreSQL database → server `localhost`, database `ecommerce_analytics`, Import mode.

## Dashboard Pages

1. **Home** — navigation
2. **Sales Overview** — total sales, orders, customers, average order value, monthly trend, top categories, order status breakdown
3. **Product & Customer Analysis** — top/bottom categories and products, sales and unique customers by state, top cities, repeat customers, review score by category
4. **Payment, Delivery & Customer Satisfaction** — payment method breakdown, delivery performance, review score distribution, late-vs-on-time satisfaction comparison

## Known Limitations

- The dataset has no product name field — products are identified only by `product_id`.
- Average review score by category averages at the item level, since a single order (and its one review) can span multiple categories.
- No cost or profit data exists in this dataset; no margin figures are calculated anywhere in this project.
- `geolocation` is excluded from direct joins due to repeated, non-unique zip-code prefixes.
- Data covers 2016–2018 only and reflects historical Brazilian marketplace conditions, in BRL — not current performance.

Full discussion in [`report/Olist_E-Commerce_Analytics_Project_Report.docx`](report/Project Report.docx).

## Dataset Source

[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)

## Author

Samir Samad
