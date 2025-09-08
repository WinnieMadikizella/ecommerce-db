# E-commerce Relational Database System | Retail & Technology Industry
![MySQL](https://img.shields.io/badge/Database-MySQL-blue?logo=mysql&logoColor=white)
![Normalization](https://img.shields.io/badge/Schema-Normalized-green)
![License](https://img.shields.io/badge/License-MIT-yellow)
---

## Executive Summary  
The retail and e-commerce sector faces challenges with **scalability, fragmented data, and poor visibility** into customer and transaction trends.  

This project delivers a **normalized relational database schema** designed to:  
- Guarantee **data integrity** through structured relationships and constraints.  
- Act as a **single source of truth** for customers, products, and transactions.  
- Provide **actionable insights** to stakeholders across retail, finance, and technology teams.  

**Impact:** A robust foundation capable of supporting **10k+ customers**, **50k+ transactions/month**, and enabling **data-driven decisions** that improve efficiency and profitability.  

---

## Business Problem  
Retail companies often struggle with:  
- Dispersed data across systems, leading to inefficiencies and errors.  
- Manual reporting that delays decision-making.  
- A lack of clear, enforceable relationships between customers, products, orders, and payments.  

This project addresses these gaps by providing a **scalable relational database** that ensures **referential integrity, efficient querying, and long-term growth potential**.  

---

## Methodology  
The schema was designed and implemented using **best practices in database engineering**:  
1. **Requirement Analysis** – Identified key entities (users, products, variants, orders, payments).  
2. **Normalization (1NF → 3NF)** – Eliminated redundancy, improved consistency.  
3. **ERD Modeling** – Mapped real-world interactions using Crow’s Foot notation.  
4. **SQL Implementation** – Built with MySQL (InnoDB) and optimized for production readiness.  

---

## Skills Applied  
- **Database Design**: ERD modeling, relational mapping, normalization.  
- **SQL Development**: DDL (tables, constraints), DML (seed data).  
- **Data Integrity**: `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK`, `ON UPDATE/DELETE` rules.  
- **Performance & Scalability**: Indexes, foreign keys, schema optimization.  
- **Collaboration Tools**: Git, GitHub for version control & project delivery.  

### Specific Skills  
- MySQL (InnoDB)  
- Referential Integrity Enforcement  
- Query Optimization & Indexing  
- Relational Modeling (1:1, 1:M, M:N)  
- Schema design for scalability & analytics integration  

---

## Results, Learnings & Recommendations  

### Results  
- Delivered a **customer-centric schema** with unique IDs and activity tracking.  
- Built a **scalable product catalog** supporting categories, variations, and currencies.  
- Enabled **secure order processing** by linking orders, items, and payments with strict FK constraints.  
- Produced **clean, analytics-ready data**, enabling direct integration with BI dashboards.  

### Learnings  
- **Normalization** significantly boosts efficiency and maintainability.  
- Constraints like **PKs & FKs** enforce data quality at scale.  
- Stakeholders view the schema differently:  
  - Managers → focus on trends.  
  - Finance → reconciliation & compliance.  
  - Tech → seamless integration.  
- Schema design must balance **performance vs. scalability** for long-term use.  

### Recommendations (per stakeholder)  
- **Retail Managers** - Use schema for sales analysis & demand forecasting to reduce stockouts.  
- **Finance Teams** - Automate reconciliation and revenue tracking from payments for audit compliance.  
- **Marketing Teams** - Segment customers and tailor campaigns using order histories.  
- **Tech Teams** - Integrate schema with web/mobile apps & APIs for real-time transactions.  
- **Executives & Investors** - Leverage analytics to guide expansion, track ROI, and evaluate performance.  

---

## Next Steps & Limitations  
### Next Steps  
1. **BI Integration** – Connect to Power BI/Tableau for dashboards.  
2. **ETL Pipelines** – Consolidate online, POS, and mobile sales into one system.  
3. **Advanced Analytics** – Enable segmentation, churn prediction, and forecasting.  
4. **Data Warehouse Integration** – Long-term trend and historical analysis.  
5. **Fraud Detection** – Add user activity logs for monitoring & prevention.  
6. **Scalability** – Explore partitioning and sharding for millions of transactions.  

### Limitations  
- No **recommendation engine** included (future extension).  
- Sharding/partitioning needed for **extreme-scale operations**.  
- Real-time analytics require **OLTP + OLAP hybrid architecture**.  

---

## Deliverables  
- **ecommerce.sql** → Complete MySQL schema with constraints, relationships, and seed data.  
- **ERD Diagram** → Crow’s Foot notation (exportable PNG/PDF). 

![E-commerce Store ERD](./ecommerce_store.png)

- **Sample SELECT queries** → Reporting queries for Retail, Finance, and Tech stakeholders
-- Finance: Total revenue per month
```sql
SELECT DATE_FORMAT(created_at, '%Y-%m') AS month,
       SUM(amount) AS total_revenue
FROM payments
GROUP BY month;
```
-- Retail Managers: Top 5 products by sales
```sql
SELECT p.name, SUM(oi.quantity) AS total_sold
FROM order_items oi
JOIN product_variants pv ON oi.variant_id = pv.id
JOIN products p ON pv.product_id = p.id
GROUP BY p.name
ORDER BY total_sold DESC
LIMIT 5;
```

-- Tech Teams: Payment integrity check
```sql
SELECT o.id AS order_id,
       SUM(oi.quantity * oi.unit_price) AS expected_total,
       SUM(py.amount) AS total_paid
FROM orders o
JOIN order_items oi ON o.id = oi.order_id
LEFT JOIN payments py ON o.id = py.order_id
GROUP BY o.id
HAVING total_paid <> expected_total;
```
