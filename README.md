# ☕ Qahwa Lane | Coffee Chain Sales & Business Performance Analysis

<p align="center">
  <strong>End-to-End Data Analytics Project</strong><br>
  Turning Retail Transaction Data into Actionable Business Insights
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Project-Data%20Analytics-1F6FEB?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Excel-Advanced-217346?style=for-the-badge&logo=microsoft-excel&logoColor=white" />
  <img src="https://img.shields.io/badge/Power%20Query-Data%20Transformation-742774?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Power%20Pivot-Data%20Modeling-D83B01?style=for-the-badge" />
  <img src="https://img.shields.io/badge/DAX-Business%20Metrics-F2C811?style=for-the-badge" />
</p>

---

## 01 | Executive Summary

**Qahwa Lane** is a fictional Saudi coffee shop chain operating across multiple cities and sales channels.

This project aims to evaluate the company's sales performance, product contribution, customer purchasing patterns, channel effectiveness, and store-level profitability through a structured data analytics workflow.

Using Microsoft Excel, Power Query, Power Pivot, and DAX, the project transforms raw operational data into a relational analytical model designed to support business reporting and data-driven decision-making.

The analysis focuses not only on revenue performance but also on the operational and commercial factors influencing profitability.

## 02 | Business Context

The business operates through five coffee shop locations across three Saudi cities, serving customers through multiple channels:

- In-store
- Drive-thru
- Delivery App
- Mobile App

The dataset covers a two-year business period and includes transaction records, product information, store details, monthly operating expenses, and calendar attributes.

Management needs a consolidated view of business performance to identify growth opportunities, evaluate operational efficiency, and understand profitability drivers.

## 03 | Business Objectives & Key Questions

The analysis is designed around the following business questions:

| Business Area | Key Business Question |
|---|---|
| Sales Performance | Is the business achieving sustainable sales growth? |
| Store Performance | Which locations contribute most to revenue and profitability? |
| Sales Channels | Which sales channels drive the highest business contribution? |
| Time Intelligence | When does the business experience peak demand? |
| Seasonality | How do Ramadan, weekends, and seasonal events affect sales? |
| Product Performance | Which products and categories generate the strongest results? |
| Pricing Strategy | Did the January 2026 price increase influence transaction volume? |
| Store Expansion | Are newly opened stores covering their operating costs? |
| Delivery Profitability | Are delivery sales profitable after platform commissions? |

**Additional analytical focus:**
- Discount effectiveness and revenue impact.
- Payment method distribution.
- Sales performance by city.
- Product-level profitability.
- Revenue growth compared with operating cost growth.

## 04 | Dataset Overview

The analytical model consists of six interconnected datasets.

| Dataset | Description | Data Model Role |
|---|---|---|
| `sales_transactions` | Detailed POS transaction line items | Fact Table |
| `store_monthly_costs` | Monthly operating expenses by store | Fact Table |
| `products` | Product attributes, categories, prices, and unit costs | Dimension |
| `stores` | Store attributes, formats, and opening dates | Dimension |
| `cities` | City and regional attributes | Dimension |
| `calendar` | Date attributes, seasons, holidays, and business events | Dimension |

### Data Coverage

- 5 Store Locations
- 3 Cities
- 31 Products
- 2 Fact Tables
- 4 Dimension Tables
- Approximately 355K transaction rows in the current prepared workbook

*Transaction row counts refer to the current prepared workbook, not the original raw source.*

## 05 | Data Preparation & Quality Management

Data preparation is a critical stage of this project. The source data contains multiple quality issues that require systematic treatment before analytical modeling.

The preparation process addresses:

- Inconsistent date formats.
- Standardization of payment method values.
- Missing payment method entries.
- Incorrect transaction quantity signs.
- Unusually large quantity values.
- Invalid store references.
- Unknown product identifiers.
- Transactions recorded before store opening.
- Inconsistent product category labels.
- Missing product costs.
- Inconsistent city naming.
- Numeric values stored as text.
