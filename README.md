# Ecommerce-PostgreSQL-Analysis
PostgreSQL-based analysis of e-commerce data including sales, customers, web analytics, marketing performance, and RFM segmentation. Includes advanced SQL queries with joins, aggregations, window functions, cohort analysis, and funnel metrics for business insights. Ideal for demonstrating SQL analytics skills and real-world e-commerce scenarios.

# Project Overview

This project involves analyzing an e-commerce dataset using PostgreSQL to extract actionable insights on sales performance, customer behavior, web sessions, marketing effectiveness, and product trends.

The objective is to demonstrate SQL skills, including joins, aggregations, window functions, cohort analysis, and funnel analytics, by solving real-world business questions.

Objectives

Analyze daily revenue, order trends, and product category performance.

Differentiate new vs. repeat customers and their purchase behavior.

Evaluate web session traffic, conversion funnels, and device performance.

Measure marketing KPIs like CAC (Customer Acquisition Cost) and ROAS (Return on Ad Spend).

Perform cohort retention analysis and compute customer lifetime value (LTV).

Segment customers using RFM (Recency, Frequency, Monetary) analysis for strategic marketing.

# Tools & Technologies

PostgreSQL – for database storage and query execution

SQL (Advanced) – joins, aggregation, window functions, CTEs, and cohort analysis

Optional: pgAdmin / DBeaver – for interactive query testing

# Analysis Performed
# A. Core SQL (Joins & Aggregation)

Revenue by Day – Calculate daily revenue for paid orders including discounts, shipping, and tax.

Top Categories – Identify top product categories by revenue for July 2025 (exclude refunded/cancelled orders).

New vs Repeat Orders – Count new vs repeat orders daily in July 2025.

Average Order Value by Traffic Source – Compute AOV per session source that resulted in purchase.

# B. Web Analytics & Funnel

Conversion Funnel – Pageview → view_product → add_to_cart → begin_checkout → purchase for July 2025.

Session-to-Order Attribution – Attribute each paid order to the most recent session within 7 days.

Device Split – Purchase conversion rate by device type (desktop/mobile/tablet).

# C. KPIs & Cohorts

CAC & Blended ROAS (Week 27, 2025) – Compute Customer Acquisition Cost and Return on Ad Spend per marketing channel.

Monthly Cohort Retention – % of July 2025 first-time customers who placed orders in August 2025.

Category Mix for First Orders – Share of each product category in customer’s first paid order.

# D. Advanced Analysis (Window Functions)

90-Day LTV – Gross revenue per customer (exclude refunds) for customers acquired in July 2025.

RFM Bucketing – Compute Recency, Frequency, and Monetary scores as of 2025-08-15; assign terciles and create RFM scores.

# Key Insights

Sales Trends: Daily revenue and category performance show peak sales days and popular products.

Customer Behavior: Majority of revenue comes from repeat customers; cohort analysis highlights retention challenges.

Marketing Effectiveness: Channel-wise CAC and Blended ROAS identifies the most cost-effective campaigns.

Web Funnel & Conversion: Funnel drop-offs pinpoint areas for website optimization; mobile vs desktop conversion trends highlighted.

Customer Segmentation: RFM analysis enables identification of high-value and at-risk customers for targeted marketing.
