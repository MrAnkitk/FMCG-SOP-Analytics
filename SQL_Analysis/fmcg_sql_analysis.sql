-- Stage 2 – Business Analysis

--Query 1: Sales Performance by Region & Product Category
SELECT c."Region", p."Category",
    COUNT(DISTINCT s."InvoiceNo") AS total_orders, SUM(s."Quantity") AS total_quantity,

    ROUND(SUM(s."SalesAmount")::numeric, 2)AS total_sales,

    ROUND(SUM(s."CostAmount")::numeric, 2)AS total_cost,ROUND
	(SUM(s."SalesAmount" - s."CostAmount")::numeric,2) AS total_profit

FROM sop.fact_sales s
INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
INNER JOIN sop.dim_product p ON s."ProductKey" = p."ProductKey"
GROUP BY c."Region", p."Category"
ORDER BY total_sales DESC;

-- 1. Key findings
-- HIGHEST SALES COMBINATION | North – Beverages ₹40.88 Cr | Total profit: ₹12.62 Cr
-- HIGHEST PROFIT COMBINATION | North – Beverages ₹12.62 Cr
-- HIGHEST QUANTITY SOLD | North – Snacks 687,566
-- LOWEST SALES COMBINATION | East – Home Care ₹31.14 Cr

-- Query 2 – Monthly Sales Trend Analysis
SELECT d."Year",d."MonthNo",d."MonthName", COUNT(DISTINCT s."InvoiceNo") AS total_orders, SUM(s."Quantity") AS total_quantity,
    ROUND(SUM(s."SalesAmount")::numeric, 2) AS total_sales,
    ROUND(SUM(s."CostAmount")::numeric, 2) AS total_cost,
    ROUND(SUM(s."SalesAmount" - s."CostAmount")::numeric,2) AS total_profit
FROM sop.fact_sales s
INNER JOIN sop.dim_date d ON s."DateKey" = d."DateKey"
GROUP BY d."Year", d."MonthNo", d."MonthName"
ORDER BY d."Year", d."MonthNo";

--1. Sales trend – key findings
-- Annual sales performance
-- Period		Total Sales
-- 2024			₹363.71 Cr
-- 2025			₹359.39 Cr
-- 2026 Jan–Jun	₹180.82 Cr

-- 2025 vs 2024 | -1.19% | Full-year sales decline
-- 2026 Jan–Jun vs 2025 Jan–Jun | +1.65% | Comparable six-month sales growth

-- 2. Monthly observations
-- - July 2024: Highest monthly sales – approximately ₹31.40 Cr.
-- - February 2024: Lowest monthly sales – approximately ₹28.17 Cr.
-- - July 2025: Highest monthly sales – approximately ₹31.02 Cr.
-- - February 2025: Lowest monthly sales – approximately ₹27.58 Cr.
-- - March 2026: Highest monthly sales so far – approximately ₹30.98 Cr.

-- Query 3 – Year-over-Year (YoY) Sales Growth.
WITH monthly_sales AS ( SELECT d."Year", d."MonthNo", d."MonthName", SUM(s."SalesAmount") AS total_sales
FROM sop.fact_sales s
INNER JOIN sop.dim_date d ON s."DateKey" = d."DateKey"
GROUP BY d."Year", d."MonthNo",d."MonthName"),

yearly_comparison AS (SELECT "Year",  "MonthNo", "MonthName", total_sales,LAG(total_sales) 
OVER ( PARTITION BY "MonthNo" ORDER BY "Year" ) AS previous_year_sales FROM monthly_sales)
SELECT "Year", "MonthNo", "MonthName",
    ROUND(total_sales::numeric, 2) AS current_sales,
    ROUND(previous_year_sales::numeric, 2)AS previous_year_sales,
    ROUND( ( (total_sales - previous_year_sales)/ NULLIF(previous_year_sales, 0))::numeric * 100, 2) AS yoy_growth_pct
FROM yearly_comparison
ORDER BY "MonthNo","Year";

-- 1. Business insights
-- 2025 vs 2024 – Full-year performance | -1.19% | Annual sales decline
-- 2026 vs 2025 – January to June | +1.65% | Comparable six-month sales growth
-- Best monthly growth in 2026 | +3.92% | April 2026
-- Weakest monthly growth in 2026 | -0.96% | May 2026

-- 2. Analyst observations
-- - 2025 mein 12 mein se 9 months ki sales previous year se decline hui.
-- - October 2025 mein highest monthly decline tha: -4.22%.
-- - 2026 ke first six months mein 5 months positive growth dikhate hain.
-- - May 2026 abhi bhi negative growth mein hai.

-- Query 4 – Actual Sales vs Budget Analysis
WITH actual_sales AS (
SELECT d."Year", d."MonthNo", c."Region", SUM(s."SalesAmount") AS actual_sales, SUM(s."SalesAmount" - s."CostAmount") AS actual_profit
    FROM sop.fact_sales s
    INNER JOIN sop.dim_date d ON s."DateKey" = d."DateKey"
    INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
    GROUP BY d."Year", d."MonthNo", c."Region")

SELECT  b."Year",  b."MonthNo", b."Region",
    ROUND(b."BudgetSales"::numeric, 2)AS budget_sales,
    ROUND(a.actual_sales::numeric, 2) AS actual_sales,
    ROUND( (a.actual_sales - b."BudgetSales")::numeric, 2 ) AS sales_variance,
    ROUND( ( (a.actual_sales - b."BudgetSales") / NULLIF(b."BudgetSales", 0) )::numeric * 100,2 ) AS sales_variance_pct,
    ROUND(b."BudgetProfit"::numeric, 2) AS budget_profit,
    ROUND(a.actual_profit::numeric, 2)AS actual_profit,
    ROUND( (a.actual_profit - b."BudgetProfit")::numeric, 2) AS profit_variance
FROM sop.fact_budget b

INNER JOIN actual_sales a ON b."Year" = a."Year"
    AND b."MonthNo" = a."MonthNo"
    AND TRIM(b."Region") = TRIM(a."Region")
ORDER BY b."Year", b."MonthNo", b."Region";

-- 1. Annual Budget vs Actual performance
-- Amounts in ₹ Crore; 2026 covers January–June only.
-- Year	Budget Sales	Actual Sales	Variance
-- 2024	365.88			363.71			-0.59%
-- 2025	376.21			359.39			-4.47%
-- 2026	185.52			180.82			-2.53%

-- Business observations
-- - 2024: Actual sales budget se sirf 0.59% kam hain.
-- - 2025: Actual sales budget se 4.47% kam hain. 60 region-month combinations mein 54 budget se below hain.
-- - 2026: First six months mein actual sales budget se 2.53% kam hain. 30 combinations mein 23 below budget hain.


-- Query 5A — Top 10 Products by Revenue
SELECT p."ProductKey", p."ProductName", p."Brand",  p."Category", SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND(SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2 ) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_product p ON s."ProductKey" = p."ProductKey"
GROUP BY  p."ProductKey", p."ProductName", p."Brand", p."Category"
ORDER BY total_revenue DESC
LIMIT 10;

-- Business insights
-- Highest revenue product | ₹3.55 Cr | Product 55 — Personal Care
-- Gross profit | ₹1.13 Cr
-- Profit margin | 31.88%
-- Quantity sold 32,784
-- Total cost ₹2.42 Cr

-- Important observations
-- 1. Product 55: Top revenue generator, with a healthy 31.88% profit margin.
-- 2. Product 337: Highest profit margin among these 10 products (40.87%) and highest gross profit (₹1.42 Cr), despite ranking seventh in revenue.
-- 3. Product 233: High sales revenue, but its margin is only 11.91%.
-- 4. Product 450: Revenue is relatively high, but its margin is just 12.30%.
-- 5. Personal Care: Appears four times among the top 10 products, making it the most represented category in this list.

-- Query 5B — Top 10 Products by Gross Profit

SELECT p."ProductKey", p."ProductName", p."Brand",  p."Category",
    SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(  SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2 ) AS gross_profit,
    ROUND(  ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC,  2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_product p ON s."ProductKey" = p."ProductKey"
GROUP BY p."ProductKey",  p."ProductName",  p."Brand", p."Category"
ORDER BY gross_profit DESC
LIMIT 10;

-- Query 5B — Business insights
-- Highest gross profit | ₹1.56 Cr | Product 32 — Personal Care
-- Profit margin 49.92%
-- Revenue ₹3.13 Cr

-- - Product 32 is the highest gross-profit contributor in this result.
-- - Product 337 appears in both Top 10 lists, indicating strong revenue and profit performance.
-- - Brand 14 has three products in the Top 10 by profit.
-- - Home Care and Beverages each have three products? Actually, Home Care has three? Products 225, 343 and 6; Beverages has two. This suggests Home Care is well represented in this particular list.

-- Next: Query 5C — High Revenue but Low Profit Products

SELECT p."ProductKey", p."ProductName", p."Brand", p."Category", SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND( SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2 ) AS gross_profit,
    ROUND( (  SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_product p ON s."ProductKey" = p."ProductKey"
GROUP BY   p."ProductKey",  p."ProductName",  p."Brand", p."Category"
HAVING  SUM(s."SalesAmount") > 30000000
ORDER BY profit_margin_pct ASC
LIMIT 10;

-- Query 5C — High Revenue, Low Profitability
-- Lowest profit margin
-- 11.91% | Product 233 — Dairy | Revenue: ₹3.47 Cr · Gross Profit: ₹41.33 Lakh

-- Second lowest margin
-- 12.30% | Product 450 — Personal Care | Revenue: ₹3.49 Cr · Gross Profit: ₹42.95 Lakh

-- Business observations
-- 1. Product 233: Highest revenue among these results nahi, lekin lowest margin (11.91%) hai.
-- 2. Product 450: ₹3.49 Cr revenue ke bawajood margin sirf 12.30% hai.
-- 3. Dairy category: Top 10 low-margin products mein 3 products hain — Product 233, 76 and 422.
-- 4. Product 215: Snacks category mein 12.43% margin ke saath low profitability show karta hai.
-- 5. Product 176: Is list mein comparatively better margin (17.91%) hai, lekin phir bhi investigation-worthy hai.

-- Query 5D — Category-wise Product Profitability
SELECT p."Category", COUNT(DISTINCT p."ProductKey") AS total_products,
    SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND(  SUM(s."SalesAmount" - s."CostAmount")::NUMERIC,  2 ) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_product p ON s."ProductKey" = p."ProductKey"
GROUP BY p."Category"
ORDER BY total_revenue DESC;

-- Query 5D — Category-wise Profitability Insights
-- Highest revenue category | ₹194.86 Cr | Beverages | Gross Profit: ₹60.31 Cr · Margin: 30.95%
-- Highest gross profit margin | 31.60% | Home Care | Revenue: ₹161.29 Cr · Gross Profit: ₹50.96 Cr

-- Business interpretation
-- 1. Beverages: Highest revenue and gross profit generate kar raha hai.
-- 2. Home Care: Lowest revenue ke bawajood highest profit margin hai.
-- 3. Snacks: Revenue second highest hai, lekin margin sabse kam (29.71%) hai.
-- 4. Personal Care: Revenue third highest hai, lekin gross profit second highest hai.
-- 5. Dairy: Revenue aur profit dono mein fourth position par hai.
-- Important analyst insight: Beverages revenue growth ke liye strong category hai, jabki Home Care margin performance mein lead karta hai. Snacks ki profitability investigate karna useful hoga.

-- Query 6 — Customer Performance Analysis
-- Top 10 Customers by Revenue
SELECT c."CustomerKey", c."CustomerName",c."Segment", c."Channel", c."Region",
    COUNT(DISTINCT s."InvoiceNo") AS total_invoices,
    SUM(s."Quantity") AS total_quantity_purchased,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND( SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2 ) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
GROUP BY c."CustomerKey", c."CustomerName", c."Segment", c."Channel", c."Region"
ORDER BY total_revenue DESC
LIMIT 10;

-- Query 6A — Top 10 Customers by Revenue
-- Highest revenue customer | ₹30.23 Lakh | Customer 45 — Retail / Retailer / North
-- Important observations
-- 1. Customer 45: Highest revenue generate karta hai — ₹30.23 lakh.
-- 2. Customer 741: ₹9.64 lakh gross profit ke saath Top 10 mein highest gross profit generate karta hai.
-- 3. Customer 1326: Highest profit margin (32.46%) hai.
-- 4. Customer 3972: Highest invoice count (89) hai.
-- 5. North and East: Top 10 mein North ke 3 aur East ke 3 customers hain.

-- 6B — Customer Segment Performance
SELECT c."Segment",COUNT(DISTINCT c."CustomerKey") AS total_customers, COUNT(DISTINCT s."InvoiceNo") AS total_invoices,
    SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND( SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount")  / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
GROUP BY c."Segment"
ORDER BY total_revenue DESC;

-- Query 6B — Customer Segment Performance
-- Highest revenue segment | ₹230.46 Cr |Wholesale | Gross Profit: ₹70.93 Cr · Profit Margin: 30.78%
-- Business insights
-- 1. Wholesale: Highest revenue and gross profit contributor.
-- 2. Institutional: Highest customer count (1,273), but revenue second highest.
-- 3. Modern Trade: Wholesale ke equal highest profit margin (30.78%).
-- 4. Retail: Revenue aur gross profit dono mein fourth position.
-- 5. Profitability: All four segments have very similar margins (30.73%–30.78%).

-- Query 6C — Channel-wise Customer Performance
SELECT c."Channel", COUNT(DISTINCT c."CustomerKey") AS total_customers, COUNT(DISTINCT s."InvoiceNo") AS total_invoices,
    SUM(s."Quantity") AS total_quantity_sold,
    ROUND(SUM(s."SalesAmount")::NUMERIC, 2) AS total_revenue,
    ROUND( SUM(s."SalesAmount" - s."CostAmount")::NUMERIC, 2 ) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
GROUP BY  c."Channel"
ORDER BY total_revenue DESC;

-- Query 6C — Channel-wise Performance
-- Highest revenue channel | ₹190.18 Cr | Distributor | Gross Profit: ₹58.47 Cr · Margin: 30.74%

-- Business observations
-- 1. Distributor: Highest revenue, gross profit and customer count.
-- 2. Retailer: Highest profit margin (30.90%).
-- 3. Wholesaler: Lowest margin (30.66%).
-- 4. E-commerce: Lowest revenue among the five channels.
-- 5. Channel profitability: All five margins are close, between 30.66% and 30.90%.

-- Query 6D — Region-wise Customer Performance
SELECT c."Region", COUNT(DISTINCT c."CustomerKey") AS total_customers, COUNT(DISTINCT s."InvoiceNo") AS total_invoices,
    SUM(s."Quantity") AS total_quantity_sold,
    ROUND( SUM(s."SalesAmount")::NUMERIC, 2 ) AS total_revenue,
    ROUND( SUM(s."CostAmount")::NUMERIC, 2) AS total_cost,
    ROUND( SUM(s."SalesAmount" - s."CostAmount")::NUMERIC,2) AS gross_profit,
    ROUND( ( SUM(s."SalesAmount" - s."CostAmount") / NULLIF(SUM(s."SalesAmount"), 0) * 100 )::NUMERIC, 2 ) AS profit_margin_pct
FROM sop.fact_sales s
INNER JOIN sop.dim_customer c ON s."CustomerKey" = c."CustomerKey"
GROUP BY  c."Region"
ORDER BY total_revenue DESC;

-- Query 6D — Region-wise Customer Performance
-- Highest revenue region | ₹188.96 Cr | North | Gross Profit: ₹58.10 Cr · Margin: 30.75%

-- Business observations
-- 1. North: Highest revenue, customer count and gross profit.
-- 2. West: Revenue mein second position, lekin lowest margin (30.69%).
-- 3. East: Lowest revenue, but highest margin (30.82%).
-- 4. South: Second-highest margin (30.78%).
-- 5. Regional margins ka difference bahut chhota hai — sirf 0.13 percentage points.

-- Query 7 — Inventory Performance Analysis
-- Warehouse-wise Inventory Analysis
SELECT w."WarehouseKey", w."WarehouseName", COUNT(DISTINCT i."ProductKey") AS total_products,
    SUM(i."OpeningStock") AS total_opening_stock, SUM(i."ReceivedQty") AS total_received_qty,
    SUM(i."IssuedQty") AS total_issued_qty, SUM(i."ClosingStock") AS total_closing_stock,
    SUM(i."ClosingStock" - i."OpeningStock") AS net_stock_change
FROM sop.fact_inventory i
INNER JOIN sop.dim_warehouse w ON i."WarehouseKey" = w."WarehouseKey"
GROUP BY w."WarehouseKey", w."WarehouseName"
ORDER BY total_closing_stock DESC;

-- Warehouse-wise Inventory Insights
-- Highest closing stock | 7,85,36,821 | WH-South-09 | Opening stock: 7,78,09,294 · Net increase: 7,27,527
-- Key observations
-- 1. WH-South-09: Highest closing stock — 7.85 crore units.
-- 2. WH-Central-05: Second-highest closing stock.
-- 3. WH-North-03: Lowest closing stock among the 10 warehouses.
-- 4. WH-East-06: Highest net stock increase (9,84,257 units).
-- 5. All warehouses: Each warehouse has 500 distinct products.

-- Query 7B — Product-wise Inventory Analysis

SELECT p."ProductKey", p."ProductName", p."Category", SUM(i."OpeningStock") AS total_opening_stock,
    SUM(i."ReceivedQty") AS total_received_qty,
    SUM(i."IssuedQty") AS total_issued_qty,
    SUM(i."ClosingStock") AS total_closing_stock,
    SUM( i."ClosingStock" - i."OpeningStock" ) AS net_stock_change
FROM sop.fact_inventory i
INNER JOIN sop.dim_product p ON i."ProductKey" = p."ProductKey"
GROUP BY p."ProductKey", p."ProductName", p."Category"
ORDER BY total_closing_stock DESC
LIMIT 10;

-- Query 7B — Top 10 Products by Closing Stock
-- Highest inventory product | 20,29,146 | Product 225 — Home Care
-- Opening Stock: 19,92,955 · Net Increase: 36,191

-- Key observations
-- 1. Product 225: Highest closing stock — 20,29,146 units.
-- 2. Product 477: Second-highest closing stock — 19,13,112 units.
-- 3. Product 32: Personal Care category ka product hai, aur iska gross profit bhi hamare earlier analysis mein Top 10 mein tha.
-- 4. Home Care: Top 10 mein 4 products hain.
-- 5. Dairy: Top 10 mein 4 products hain.

-- Query 7C — Lowest 10 Products by Closing Stock
SELECT p."ProductKey", p."ProductName", p."Category", SUM(i."OpeningStock") AS total_opening_stock,
    SUM(i."ReceivedQty") AS total_received_qty, SUM(i."IssuedQty") AS total_issued_qty,
    SUM(i."ClosingStock") AS total_closing_stock,
    SUM( i."ClosingStock" - i."OpeningStock" ) AS net_stock_change
FROM sop.fact_inventory i
INNER JOIN sop.dim_product p ON i."ProductKey" = p."ProductKey"
GROUP BY p."ProductKey", p."ProductName", p."Category"
ORDER BY total_closing_stock ASC
LIMIT 10;

-- Query 7C — Lowest 10 Products by Closing Stock
-- Lowest closing stock | 11,64,671 | Product 305 — Dairy | Opening Stock: 11,64,053 · Net Increase: 618

-- Business interpretation
-- 1. Product 305: Lowest closing stock hai, lekin opening stock se stock decrease nahi hua.
-- 2. Product 208: Is list mein sabse bada net stock decrease hai.
-- 3. Product 411: Issued quantity received quantity se zyada hai.
-- 4. Product 139: Is product mein bhi stock decrease hua hai.
-- 5. Personal Care: Lowest-stock list mein 4 products hain.

-- Query 7D — Inventory Movement & Stock Reconciliation
SELECT COUNT(*) AS total_inventory_records,
    SUM(
        CASE
            WHEN "ClosingStock" =
                 "OpeningStock" + "ReceivedQty" - "IssuedQty"
            THEN 1
            ELSE 0
        END
    ) AS matched_records,
    SUM(
        CASE
            WHEN "ClosingStock" <>
                 "OpeningStock" + "ReceivedQty" - "IssuedQty"
            THEN 1
            ELSE 0
        END
    ) AS mismatched_records,
    SUM(
        CASE
            WHEN "ClosingStock" <
                 "OpeningStock" + "ReceivedQty" - "IssuedQty"
            THEN 1
            ELSE 0
        END
    ) AS lower_than_expected,
    SUM(
        CASE
            WHEN "ClosingStock" >
                 "OpeningStock" + "ReceivedQty" - "IssuedQty"
            THEN 1
            ELSE 0
        END
    ) AS higher_than_expected
FROM sop.fact_inventory;

-- Tumhare Query 7D — Inventory Movement & Stock Reconciliation ka result:
-- Validation				Records
-- Total inventory records	100,000
-- Matched records			100,000
-- Mismatched records		0
-- Lower than expected		0
-- Higher than expected 	0

-- Query 7E — Monthly Inventory Movement Trend
SELECT d."Year", d."MonthNo", d."MonthName",
    SUM(i."OpeningStock") AS total_opening_stock,
    SUM(i."ReceivedQty") AS total_received_qty,
    SUM(i."IssuedQty") AS total_issued_qty,
    SUM(i."ClosingStock") AS total_closing_stock,
    SUM(i."ReceivedQty" - i."IssuedQty") AS net_stock_movement
FROM sop.fact_inventory i
INNER JOIN sop.dim_date d ON i."DateKey" = d."DateKey"
GROUP BY d."Year", d."MonthNo", d."MonthName"
ORDER BY d."Year",d."MonthNo";

-- 1. Key observations
-- Observation						Month		Quantity
-- Highest received quantity		Aug 2025	8,756,797
-- Lowest received quantity			Feb 2025	7,520,588
-- Highest issued quantity			Aug 2025	8,568,808
-- Lowest issued quantity			Feb 2025	7,292,703
-- Highest net stock movement		Apr 2025	+379,070
-- Lowest net stock movement		Jun 2025	-2,927
-- 2. Business interpretation
-- A. Stock receipts vs issues
-- Most months mein received quantity, issued quantity se zyada hai. Isliye net stock movement positive raha.
-- B. June 2025 needs attention

-- June 2025 mein:
-- - Received: 8,222,738
-- - Issued: 8,225,665
-- - Net movement: -2,927
-- Issued quantity received quantity se slightly higher thi. Is month mein inventory movement negative raha.

-- C. 2026 trend
-- January–June 2026 ke sabhi months mein net stock movement positive hai. Iska matlab recorded receipts, issues se zyada rahe.

-- Query 7F — Category-wise Inventory Analysis
SELECT p."Category", COUNT(DISTINCT i."ProductKey") AS total_products,
    SUM(i."OpeningStock") AS total_opening_stock,
    SUM(i."ReceivedQty") AS total_received_qty,
    SUM(i."IssuedQty") AS total_issued_qty,
    SUM(i."ClosingStock") AS total_closing_stock,
    SUM(i."ReceivedQty" - i."IssuedQty") AS net_stock_movement
FROM sop.fact_inventory i
INNER JOIN sop.dim_product p  ON i."ProductKey" = p."ProductKey"
GROUP BY p."Category"
ORDER BY total_closing_stock DESC;

-- Business insights
-- 1. Snacks — Highest recorded closing stock
-- - Closing stock: 165.91 million units.
-- - Total products: 108.
-- - Highest inventory quantity among all categories.
-- 2. Dairy — Highest net stock movement
-- - Net movement: +1,595,216 units.
-- - This means received quantity exceeded issued quantity by the largest amount.
-- 3. Home Care — Lowest net stock movement
-- - Net movement: +1,032,451 units.
-- - Still positive, so receipts exceeded issues.
-- 4. No category has negative net movement
-- All five categories recorded positive net stock movement during the dataset period.

-- Query 7G — Latest Inventory Snapshot
SELECT MAX(d."Date") AS latest_inventory_date,  MAX(i."DateKey") AS latest_date_key, COUNT(*) AS records_on_latest_date
FROM sop.fact_inventory i
INNER JOIN sop.dim_date d ON i."DateKey" = d."DateKey"
WHERE i."DateKey" = ( SELECT MAX("DateKey")
FROM sop.fact_inventory);

-- Date: 30 June 2026
-- DateKey: 20260630
-- Inventory records: 112

-- Query 7G — Latest Inventory Snapshot by Warehouse
SELECT w."WarehouseName", COUNT(DISTINCT i."ProductKey") AS total_products,
    SUM(i."OpeningStock") AS opening_stock,
    SUM(i."ReceivedQty") AS received_qty,
    SUM(i."IssuedQty") AS issued_qty,
    SUM(i."ClosingStock") AS closing_stock,
    SUM(i."ReceivedQty" - i."IssuedQty") AS net_stock_movement
FROM sop.fact_inventory i
INNER JOIN sop.dim_warehouse w ON i."WarehouseKey" = w."WarehouseKey"
WHERE i."DateKey" = 20260630
GROUP BY w."WarehouseName"
ORDER BY closing_stock DESC;

-- Business interpretation
-- - WH-East-01: Highest closing stock, with 15 distinct products recorded.
-- - WH-North-08: Largest negative movement. Issued quantity exceeded received quantity by 11,862 units.
-- - WH-West-02: Largest positive movement, with receipts exceeding issues by 13,567 units.
-- - WH-West-07: Lowest closing stock, with 9 distinct products recorded.
-- 3. Important observation
-- All 10 warehouses have records, but product counts range from 9 to 15.

-- Query 7H — Latest Inventory Snapshot by Product Category
SELECT p."Category", COUNT(DISTINCT i."ProductKey") AS total_products,
    SUM(i."OpeningStock") AS opening_stock,
    SUM(i."ReceivedQty") AS received_qty,
    SUM(i."IssuedQty") AS issued_qty,
    SUM(i."ClosingStock") AS closing_stock,
    SUM(i."ReceivedQty" - i."IssuedQty") AS net_stock_movement
FROM sop.fact_inventory i
INNER JOIN sop.dim_product p  ON i."ProductKey" = p."ProductKey"
WHERE i."DateKey" = 20260630
GROUP BY p."Category"
ORDER BY closing_stock DESC;

-- Business insights
-- 1. Beverages — Highest closing stock
-- 259,391 units ka closing stock recorded hai. Is snapshot mein ye highest category hai.
-- 2. Dairy — Negative inventory movement
-- - Received: 68,545
-- - Issued: 87,894
-- - Net movement: -19,349
-- Dairy mein issued quantity received quantity se zyada hai. Is category ko inventory replenishment planning mein investigate karna chahiye.
-- 3. Personal Care — Highest positive movement
-- Net stock movement +13,294 units hai.
-- 4. Product coverage
-- Total distinct products across categories:
-- 23 + 26 + 21 + 15 + 17 = 102 products
-- Snapshot mein 112 records hain, lekin sirf 102 distinct products. Iska matlab kuch products multiple warehouses mein present hain.
-- 3. Important data-quality observation
-- Earlier tumhare dimension table mein 500 products the, lekin latest snapshot mein 102 distinct products recorded hain.

Query 8A — Production Performance Analysis
SELECT pl."PlantKey", pl."PlantName", pl."Location", SUM(pr."PlannedQty") AS total_planned_qty,
    SUM(pr."ActualQty") AS total_actual_qty,
    SUM(pr."ActualQty" - pr."PlannedQty") AS production_variance,
    ROUND( SUM(pr."ActualQty") * 100.0 / NULLIF(SUM(pr."PlannedQty"), 0), 2) AS production_achievement_pct,
    SUM(pr."RejectedQty") AS total_rejected_qty,
    SUM(pr."DowntimeHours") AS total_downtime_hours
FROM sop.fact_production pr
INNER JOIN sop.dim_plant pl ON pr."PlantKey" = pl."PlantKey"
GROUP BY pl."PlantKey", pl."PlantName",  pl."Location"
ORDER BY  production_achievement_pct DESC;

-- Important business insights
-- A. Highest production achievement — Plant D
-- - Achievement: 90.22%
-- - Shortfall: 4.56 million units.
-- - All plants ke comparison mein best achievement.
-- B. Lowest production achievement — Plant G
-- - Achievement: 89.86%.
-- - Shortfall: 4.79 million units.
-- - Is plant ka production shortfall sabse zyada hai.
-- C. Rejection analysis
-- - Highest rejected quantity: Plant A — 677,741.
-- - Lowest rejected quantity: Plant C — 655,069.
-- D. Downtime analysis
-- - Highest downtime: Plant E — 15,732.69 hours.
-- - Lowest downtime: Plant C — 14,958.72 hours.

-- Query 8B — Overall Production KPI
SELECT COUNT(*) AS total_production_records, COUNT(DISTINCT "PlantKey") AS total_plants,
    SUM("PlannedQty") AS total_planned_qty,
    SUM("ActualQty") AS total_actual_qty,
    SUM("ActualQty" - "PlannedQty") AS production_variance,
    ROUND( SUM("ActualQty") * 100.0 / NULLIF(SUM("PlannedQty"), 0), 2) AS overall_achievement_pct,
    SUM("RejectedQty") AS total_rejected_qty,
    ROUND( SUM("RejectedQty") * 100.0 / NULLIF(SUM("ActualQty"), 0), 2 ) AS rejection_rate_pct,
    ROUND( SUM("DowntimeHours")::NUMERIC, 2 ) AS total_downtime_hours
FROM sop.fact_production;

-- Business interpretation
-- A. Production achievement — 90.05%
-- Plants collectively achieved 90.05% of planned production. Approximately 9.95% of planned quantity was not achieved.
-- B. Rejection rate — 1.59%
-- Approximately 1.59% of actual production was rejected. This is a quality-performance KPI; whether it is acceptable depends on company standards.
-- C. Production shortfall — 37.16 million units
-- Actual production was 37,155,700 units below the planned quantity. This deserves investigation because production shortfall can affect demand fulfilment.
-- D. Downtime — 122,537.94 hours

-- Query 8C — Monthly Production Performance
SELECT d."Year",  d."MonthNo", d."MonthName", SUM(p."PlannedQty") AS planned_qty,
    SUM(p."ActualQty") AS actual_qty,
    SUM(p."ActualQty" - p."PlannedQty") AS production_variance,
    ROUND( SUM(p."ActualQty") * 100.0 / NULLIF(SUM(p."PlannedQty"), 0), 2 ) AS achievement_pct,
    SUM(p."RejectedQty") AS rejected_qty,
    ROUND( SUM(p."RejectedQty") * 100.0 / NULLIF(SUM(p."ActualQty"), 0), 2 ) AS rejection_rate_pct,
    ROUND( SUM(p."DowntimeHours")::NUMERIC, 2 ) AS downtime_hours
FROM sop.fact_production p
INNER JOIN sop.dim_date d ON p."DateKey" = d."DateKey"
GROUP BY d."Year", d."MonthNo",  d."MonthName"
ORDER BY d."Year", d."MonthNo";

-- Business interpretation
-- A. Production achievement
-- - August 2025 achieved the highest performance at 90.69%.
-- - June 2025 recorded the lowest at 89.51%.
-- - Achievement remains around 90% throughout the 30 months.
-- B. Production shortfall
-- October 2025 had the largest monthly shortfall of 1.35 million units. This is a useful month to investigate for production planning and capacity-related issues.
-- C. Rejection rate
-- Rejection rates stayed within 1.54%–1.63%. March 2025 had the lowest recorded rate.
-- D. Downtime
-- January 2026 had the highest downtime, while February 2026 had the lowest. However, high downtime alone does not establish the reason for lower production; plant capacity and production volume should also be considered.

-- Query 8D — Product Category-wise Production Performance
SELECT p."Category", COUNT(DISTINCT pr."ProductKey") AS total_products,
    SUM(pr."PlannedQty") AS planned_qty,
    SUM(pr."ActualQty") AS actual_qty,
    SUM(pr."ActualQty" - pr."PlannedQty") AS production_variance,
    ROUND(SUM(pr."ActualQty") * 100.0 / NULLIF(SUM(pr."PlannedQty"), 0), 2 ) AS achievement_pct,
    SUM(pr."RejectedQty") AS rejected_qty,
    ROUND( SUM(pr."RejectedQty") * 100.0 /  NULLIF(SUM(pr."ActualQty"), 0), 2 ) AS rejection_rate_pct,
    ROUND( SUM(pr."DowntimeHours")::NUMERIC, 2 ) AS downtime_hours
FROM sop.fact_production pr
INNER JOIN sop.dim_product p ON pr."ProductKey" = p."ProductKey"
GROUP BY p."Category"
ORDER BY achievement_pct DESC;

-- Highest achievement: Home Care & Personal Care — 90.18% (tie).
-- Lowest achievement: Beverages — 89.87%.
-- Highest rejection rate: Dairy & Beverages — 1.60% (tie).
-- Highest production shortfall: Snacks — 8,211,537 units.
-- Highest downtime: Snacks — 27,153.72 hours.

-- Query 9 — Logistics & Shipment Performance
SELECT  t."TransportVendor", t."TransportType", COUNT(*) AS total_shipments,
 SUM( CASE WHEN LOWER(TRIM(s."OnTimeFlag")) = '1'
              OR LOWER(TRIM(s."OnTimeFlag")) = 'true'
              OR LOWER(TRIM(s."OnTimeFlag")) = 'yes'
            THEN 1 ELSE 0 END ) AS on_time_shipments,

    SUM( CASE WHEN LOWER(TRIM(s."OnTimeFlag")) IN ('0', 'false', 'no') THEN 1 ELSE 0 END ) AS delayed_shipments,
    ROUND( SUM( CASE WHEN LOWER(TRIM(s."OnTimeFlag")) IN ('1', 'true', 'yes') THEN 1 ELSE 0
            END ) * 100.0 / COUNT(*), 2 ) AS on_time_delivery_pct,
    ROUND(SUM(s."FreightCost")::NUMERIC, 2) AS total_freight_cost
FROM sop.fact_shipment s
INNER JOIN sop.dim_transport t ON s."TransportKey" = t."TransportKey"
GROUP BY  t."TransportVendor", t."TransportType"
ORDER BY on_time_delivery_pct DESC;

-- Business insights:
-- - Highest on-time delivery: DHL Rail (51.30%).
-- - Lowest on-time delivery: BlueDart Air (48.77%).
-- - Highest freight cost: Ecom Express Road (₹12.30 Cr).
-- - Overall on-time delivery is close to 50% across the listed combinations.

-- Query 10 — Returns Analysis
SELECT  p."Category", r."ReturnReason",
    COUNT(*) AS total_return_records,
    COUNT(DISTINCT r."CustomerKey") AS unique_customers,
 SUM(r."ReturnQty") AS total_return_qty
FROM sop.fact_returns r
INNER JOIN sop.dim_product p ON r."ProductKey" = p."ProductKey"
GROUP BY p."Category", r."ReturnReason"
ORDER BY total_return_qty DESC;

-- Business insights
-- 1. Damaged: Sabse bada return reason. Beverages mein highest damaged return quantity: 46,668.
-- 2. Quality Issue: Second-largest reason. Beverages again highest: 46,520.
-- 3. Expired: Snacks mein highest: 29,844.
-- 4. Wrong Product: Snacks mein highest: 20,225.

-- Final SQL Query 11 — Forecast vs Actual Demand Analysis
WITH actual_demand AS ( SELECT d."Year", d."MonthNo", s."ProductKey", SUM(s."Quantity") AS actual_qty
    FROM sop.fact_sales s
    INNER JOIN sop.dim_date d ON s."DateKey" = d."DateKey"
    GROUP BY d."Year", d."MonthNo", s."ProductKey"),
forecast_demand AS (
    SELECT "Year", "MonthNo", "ProductKey", SUM("ForecastQty") AS forecast_qty
    FROM sop.fact_forecast GROUP BY  "Year", "MonthNo", "ProductKey")
SELECT f."Year", f."MonthNo", p."Category", SUM(f.forecast_qty) AS total_forecast_qty,
    SUM(COALESCE(a.actual_qty, 0)) AS total_actual_qty,
    SUM(COALESCE(a.actual_qty, 0) - f.forecast_qty) AS forecast_variance,
    ROUND( SUM( ABS(COALESCE(a.actual_qty, 0) - f.forecast_qty) ) * 100.0 /  NULLIF(SUM(COALESCE(a.actual_qty, 0)), 0), 2 ) AS wape_pct
FROM forecast_demand f
LEFT JOIN actual_demand a ON f."Year" = a."Year" AND f."MonthNo" = a."MonthNo" AND f."ProductKey" = a."ProductKey"
INNER JOIN sop.dim_product p ON f."ProductKey" = p."ProductKey"
GROUP BY f."Year", f."MonthNo", p."Category"
ORDER BY f."Year", f."MonthNo", p."Category";

-- Query 11 — Forecast vs Actual Demand
-- Tumhare results ka example:
-- Metric	Jan 2026 – Beverages
-- Forecast Quantity	3,264,918
-- Actual Sales Quantity	104,628
-- Variance	-3,160,290
-- WAPE	3,020.50%