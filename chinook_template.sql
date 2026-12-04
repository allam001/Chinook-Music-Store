/* =====================================================================
   CHINOOK MUSIC STORE — STUDENT ANSWER TEMPLATE
   ===================================================================== */

USE chinook;


/* =====================================================================
   OBJECTIVE QUESTIONS
   ===================================================================== */

-- O1.
-- Does any table have missing values or duplicates? If yes how would you
-- handle it ?

-- Duplicate primary-key check on customer
select
    customer_id,
    count(*) as cnt
from customer
group by customer_id
having count(*) > 1;

-- NULL profile — customer table
select
    sum(case when company is null then 1 else 0 end) as null_company,
    sum(case when state is null then 1 else 0 end) as null_state,
    sum(case when postal_code is null then 1 else 0 end) as null_postal_code,
    sum(case when phone is null then 1 else 0 end) as null_phone,
    sum(case when fax is null then 1 else 0 end) as null_fax
from customer;

-- NULL profile — track table
select
    sum(case when composer is null then 1 else 0 end) as null_composer,
    sum(case when album_id is null then 1 else 0 end) as null_album_id,
    sum(case when genre_id is null then 1 else 0 end) as null_genre_id
from track;

-- O2.
-- Find the top-selling tracks and top artist in the USA and identify their
-- most famous genres.
-- Top 5 selling tracks in the USA
select
    t.name as track_name,
    ar.name as artist_name,
    g.name as genre_name,
    sum(il.unit_price * il.quantity) as revenue,
    sum(il.quantity) as units_sold
from invoice i
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on t.track_id = il.track_id
join album al
    on al.album_id = t.album_id
join artist ar
    on ar.artist_id = al.artist_id
join genre g
    on g.genre_id = t.genre_id
where i.billing_country = 'USA'
group by
    t.name,
    ar.name,
    g.name
order by revenue desc
limit 5;

-- Top artist in the USA by revenue
select
    ar.name as artist_name,
    sum(il.unit_price * il.quantity) as revenue,
    sum(il.quantity) as units_sold
from invoice i
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on t.track_id = il.track_id
join album al
    on al.album_id = t.album_id
join artist ar
    on ar.artist_id = al.artist_id
where i.billing_country = 'USA'
group by ar.name
order by revenue desc
limit 5;

-- O3.
-- What is the customer demographic breakdown (age, gender, location) of
-- Chinook's customer base?

-- Customers by country/state/city
select country,
	state,
    city,
    count(customer_id) as customer_count
from customer
group by country,
	state,
    city
order by country,
    state,
    city;
    
-- Customers per country
select distinct country,
	count(customer_id) as customer_count
from customer
group by country
order by country;

-- O4.
-- Calculate the total revenue and number of invoices for each country, state,
-- and city:
select
    billing_country as country,
    billing_state as state,
    billing_city as city,
    count(invoice_id) as num_invoices,
    sum(total) as total_revenue
from invoice
group by
    billing_country,
    billing_state,
    billing_city
order by
    country,
    state,
    city;

-- O5.
-- Find the top 5 customers by total revenue in each country
with customer_revenue as (
    select
        c.country,
        c.customer_id,
        concat(c.first_name, ' ', c.last_name) as customer_name,
        sum(i.total) as total_revenue,
        row_number() over (
            partition by c.country
            order by sum(i.total) desc
        ) as rnk
    from customer c
    join invoice i
        on c.customer_id = i.customer_id
    group by
        c.country,
        c.customer_id,
        c.first_name,
        c.last_name
)
select
    country,
    customer_name,
    total_revenue,
    rnk
from customer_revenue
where rnk <= 5
order by
    country,
    rnk;

-- O6.
-- Identify the top-selling track for each customer
with customer_track_sales as (
    select
        i.customer_id,
        t.name as track_name,
        sum(il.quantity) as units,
        row_number() over (
            partition by i.customer_id
            order by sum(il.quantity) desc
        ) as rnk
    from invoice i
    join invoice_line il
        on i.invoice_id = il.invoice_id
    join track t
        on t.track_id = il.track_id
    group by
        i.customer_id,
        t.track_id,
        t.name
)
select
    customer_id,
    track_name,
    units
from customer_track_sales
where rnk = 1
order by customer_id;

-- O7.
-- Are there any patterns or trends in customer purchasing behavior (e.g.,
-- frequency of purchases, preferred payment methods, average order value)?
-- Store-wide averages
select
    (select avg(total)
     from invoice) as avg_order_value,

    (select count(invoice_id)
     from invoice) /
    (select count(customer_id)
     from customer) as avg_invoices_per_customer,

    (select avg(invoice_tracks.total_tracks)
     from (
         select
             invoice_id,
             sum(quantity) as total_tracks
         from invoice_line
         group by invoice_id
     ) as invoice_tracks) as avg_tracks_per_invoice;
-- Per-customer behavior profile
select
    c.customer_id,
    concat(c.first_name, ' ', c.last_name) as customer_name,
    count(i.invoice_id) as num_orders,
    round(avg(i.total),2) as avg_order_value,
    sum(i.total) as total_spend,
    datediff(
        max(i.invoice_date),
        min(i.invoice_date)
    ) as tenure_days
from customer c
join invoice i
    on c.customer_id = i.customer_id
group by
    c.customer_id,
    c.first_name,
    c.last_name
order by c.customer_id;

-- O8.
-- What is the customer churn rate?
with total as (
    select
        count(customer_id) as total
    from customer
),
last as (
    select
        c.customer_id,
        max(i.invoice_date) as recent
    from customer c
    left join invoice i
        on c.customer_id = i.customer_id
    group by
        c.customer_id
),
churned as (
    select
        count(customer_id) as churned
    from last
    where timestampdiff(
        month,
        recent,
        (select max(invoice_date) from invoice)
    ) > 3
)
select
    total.total as total_customers,
    churned.churned as churned_customers,
    round(
        churned.churned * 100.0 / total.total,
        2
    ) as churn_rate_pct
from total, churned;

-- O9.
-- Calculate the percentage of total sales contributed by each genre in the
-- USA and identify the best-selling genres and artists.
select
    g.name as genre,
    sum(il.unit_price * il.quantity) as genre_revenue,
    round(
        sum(il.unit_price * il.quantity) * 100.0 /
        (
            select sum(il2.unit_price * il2.quantity)
            from invoice i2
            join invoice_line il2
                on i2.invoice_id = il2.invoice_id
            where i2.billing_country = 'USA'
        ),
        2
    ) as pct_of_usa_sales
from invoice i
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on t.track_id = il.track_id
join genre g
    on g.genre_id = t.genre_id
where i.billing_country = 'USA'
group by g.genre_id, g.name
order by genre_revenue desc;


-- O10.
-- Find customers who have purchased tracks from at least 3 different genres
select
    c.customer_id,
    concat(c.first_name, ' ', c.last_name) as customer_name,
    count(distinct g.genre_id) as distinct_genres
from customer c
join invoice i
    on c.customer_id = i.customer_id
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on t.track_id = il.track_id
join genre g
    on g.genre_id = t.genre_id
group by
    c.customer_id,
    c.first_name,
    c.last_name
having count(distinct g.genre_id) >= 3
order by c.customer_id;

-- O11.
-- Rank genres based on their sales performance in the USA
select
    g.name as genre,
    sum(il.unit_price * il.quantity) as total_sales,
    dense_rank() over (
        order by sum(il.unit_price * il.quantity) desc
    ) as genre_rank
from invoice i
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on il.track_id = t.track_id
join genre g
    on t.genre_id = g.genre_id
where i.billing_country = 'USA'
group by g.name
order by genre_rank;

-- O12.
-- Identify customers who have not made a purchase in the last 3 months
select
    c.customer_id,
    concat(c.first_name, ' ', c.last_name) as customer_name,
    c.country,
    max(i.invoice_date) as last_purchase_date
from customer c
left join invoice i
    on c.customer_id = i.customer_id
group by
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country
having timestampdiff(
    month,
    max(i.invoice_date),
    (select max(invoice_date) from invoice)
) > 3
order by c.customer_id;

/* =====================================================================
   SUBJECTIVE QUESTIONS
   ===================================================================== */

-- S1.
-- Recommend the three albums from the new record label that should be
-- prioritised for advertising and promotion in the USA based on genre
-- sales analysis.
select
    al.title as album_title,
    ar.name as artist_name,
    g.name as genre_name,
    sum(il.unit_price * il.quantity) as total_sales
from invoice i
join invoice_line il
    on i.invoice_id = il.invoice_id
join track t
    on il.track_id = t.track_id
join genre g
    on t.genre_id = g.genre_id
join album al
    on t.album_id = al.album_id
join artist ar
    on al.artist_id = ar.artist_id
where i.billing_country = 'USA'
group by
    al.title,
    ar.name,
    g.name
order by
    total_sales desc,
    genre_name
limit 3;

-- S2.
-- Determine the top-selling genres in countries other than the USA and
-- identify any commonalities or differences.
with country_genre_sales as (
    select
        c.country,
        g.name as genre_name,
        sum(il.unit_price * il.quantity) as total_sales
    from customer c
    join invoice i
        on c.customer_id = i.customer_id
    join invoice_line il
        on i.invoice_id = il.invoice_id
    join track t
        on il.track_id = t.track_id
    join genre g
        on t.genre_id = g.genre_id
    where c.country != 'USA'
    group by
        c.country,
        g.name
),
ranked_genres as (
    select
        country,
        genre_name,
        total_sales,
        rank() over (
            partition by country
            order by total_sales desc
        ) as genre_rank
    from country_genre_sales
)
select
    country,
    genre_name,
    total_sales
from ranked_genres
where genre_rank = 1
order by country;

-- S3.
-- Customer Purchasing Behavior Analysis: How do the purchasing habits
-- (frequency, basket size, spending amount) of long-term customers differ
-- from those of new customers? What insights can these patterns provide
-- about customer loyalty and retention strategies?
with data as (
    select
        c.customer_id,
        sum(i.total) as total_spent,
        avg(i.total) as aov,
        count(distinct i.invoice_id) as order_count,
        min(i.invoice_date) as first,
        max(i.invoice_date) as recent,
        sum(il.quantity) / count(distinct i.invoice_id) as basket_size
    from customer c
    join invoice i
        on c.customer_id = i.customer_id
    join invoice_line il
        on i.invoice_id = il.invoice_id
    group by c.customer_id
),
cte1 as (
    select
        customer_id,
        total_spent,
        aov,
        order_count,
        basket_size,
        timestampdiff(month, first, recent) as tenure
    from data
),
cte2 as (
    select
        customer_id,
        total_spent,
        aov,
        order_count,
        basket_size,
        tenure,
        case
            when tenure <= 30 then 'New'
            when tenure > 40 then 'Long-Term'
            else 'Mid-Term'
        end as category
    from cte1
)
select
    category,
    round(avg(total_spent), 2) as avg_total_spent,
    round(avg(aov), 2) as avg_aov,
    round(avg(order_count), 2) as avg_order_count,
    round(avg(basket_size), 2) as avg_basket_size,
    round(avg(tenure), 2) as avg_tenure
from cte2
group by category
order by avg(tenure);


-- S4.
-- Product Affinity Analysis: Which music genres, artists, or albums are
-- frequently purchased together by customers? How can this information
-- guide product recommendations and cross-selling initiatives?
with data as (
    select distinct
        i.invoice_id,
        g.name as genre_name
    from invoice i
    join invoice_line il
        on i.invoice_id = il.invoice_id
    join track t
        on il.track_id = t.track_id
    join genre g
        on g.genre_id = t.genre_id
)
select
    d1.genre_name as genre_1,
    d2.genre_name as genre_2,
    count(*) as frequency
from data d1
join data d2
    on d1.invoice_id = d2.invoice_id
    and d1.genre_name < d2.genre_name
group by
    d1.genre_name,
    d2.genre_name
order by frequency desc
limit 3;

-- S5.
-- Regional Market Analysis: Do customer purchasing behaviors and churn rates
-- vary across different geographic regions or store locations? How might
-- these correlate with local demographic or economic factors?
select
    billing_country,
    sum(total) as revenue,
    count(invoice_id) as orders,
    count(distinct customer_id) as customers,
    round(sum(total) / count(invoice_id), 2) as aov,
    round(
        sum(total) / count(distinct customer_id), 2
    ) as revenue_per_customer,
    round(
        count(invoice_id) * 1.0 / count(distinct customer_id), 2
    ) as orders_per_customer,
    date(min(invoice_date)) as first_purchase,
    date(max(invoice_date)) as last_purchase,
    timestampdiff(
        day,
        max(invoice_date),
        current_date
    ) as days_since_last_purchase,
    rank() over (
        order by sum(total) desc
    ) as revenue_rank,
    round(
        sum(total) * 100.0 / sum(sum(total)) over (), 2
    ) as revenue_pct
from invoice
group by billing_country
order by revenue_rank;

-- S6.
-- Customer Risk Profiling: Based on customer profiles (age, gender, location,
-- purchase history), which customer segments are more likely to churn or
-- pose a higher risk of reduced spending? What factors contribute to this
-- risk?
with customer_metrics as (
    select
        c.customer_id,
        c.country,
        count(i.invoice_id) as order_count,
        sum(i.total) as total_spent,
        avg(i.total) as aov,
        max(i.invoice_date) as last_purchase,
        min(i.invoice_date) as first_purchase
    from customer c
    left join invoice i
        on c.customer_id = i.customer_id
    group by
        c.customer_id,
        c.country
),
rfm as (
    select
        customer_id,
        country,
        order_count,
        total_spent,
        aov,
        last_purchase,
        first_purchase,
        timestampdiff(
            month,
            last_purchase,
            (select max(invoice_date) from invoice)
        ) as months_inactive
    from customer_metrics
),
segmented as (
    select
        customer_id,
        country,
        order_count,
        total_spent,
        aov,
        months_inactive,
        case
            when months_inactive >= 6 then 'high_risk'
            when months_inactive between 3 and 5 then 'medium_risk'
            else 'low_risk'
        end as risk_segment
    from rfm
)
select
    country,
    risk_segment,
    count(customer_id) as customers,
    round(avg(total_spent), 2) as avg_spend,
    round(avg(order_count), 2) as avg_orders,
    round(
        sum(
            case
                when risk_segment = 'high_risk' then 1
                else 0
            end
        ) * 100.0 /
        count(customer_id),
        2
    ) as churn_rate
from segmented
group by
    country,
    risk_segment
order by
    country,
    risk_segment;

-- S7.
-- Customer Lifetime Value Modeling: How can you leverage customer data
-- (tenure, purchase history, engagement) to predict the lifetime value of
-- different customer segments? This could inform targeted marketing and
-- loyalty program strategies. Can you observe any common characteristics
-- or purchase patterns among customers who have stopped purchasing?
with customer_metrics as (
    select
        c.customer_id,
        concat(c.first_name, ' ', c.last_name) as customer_name,
        c.country,
        count(i.invoice_id) as total_orders,
        sum(i.total) as total_spent,
        avg(i.total) as avg_order_value,
        min(i.invoice_date) as first_purchase,
        max(i.invoice_date) as last_purchase,
        timestampdiff(
            month,
            min(i.invoice_date),
            max(i.invoice_date)
        ) as tenure_months
    from customer c
    left join invoice i
        on c.customer_id = i.customer_id
    group by
        c.customer_id,
        c.first_name,
        c.last_name,
        c.country
),
customer_value as (
    select
        customer_id,
        customer_name,
        country,
        total_orders,
        total_spent,
        avg_order_value,
        first_purchase,
        last_purchase,
        tenure_months,
        round(
            total_spent / nullif(tenure_months, 0),
            2
        ) as monthly_spend
    from customer_metrics
),
segmented as (
    select
        customer_id,
        customer_name,
        country,
        total_orders,
        total_spent,
        avg_order_value,
        tenure_months,
        monthly_spend,
        case
            when total_spent >= 40 then 'High Value'
            when total_spent >= 20 then 'Medium Value'
            else 'Low Value'
        end as customer_segment,
        case
            when timestampdiff(
                month,
                last_purchase,
                (select max(invoice_date) from invoice)
            ) > 3 then 'Inactive'
            else 'Active'
        end as purchase_status
    from customer_value
)
select
    customer_segment,
    purchase_status,
    count(customer_id) as total_customers,
    round(avg(total_spent), 2) as avg_lifetime_value,
    round(avg(avg_order_value), 2) as avg_order_value,
    round(avg(total_orders), 2) as avg_orders,
    round(avg(tenure_months), 2) as avg_tenure,
    round(avg(monthly_spend), 2) as avg_monthly_spend
from segmented
group by
    customer_segment,
    purchase_status
order by
    customer_segment,
    purchase_status;
    
-- S8.
-- If data on promotional campaigns (discounts, events, email marketing) is
-- available, how could you measure their impact on customer acquisition,
-- retention, and overall sales?
with date_range as (
    select
        max(invoice_date) as latest_date
    from invoice
),
campaign_sales as (
    select
        case
            when i.invoice_date >= date_sub(
                d.latest_date, interval 30 day
            )
            then 'Recent 30 Days'
            else 'Previous 30 Days'
        end as sales_period,
        count(i.invoice_id) as total_orders,
        count(distinct i.customer_id) as total_customers,
        sum(i.total) as total_revenue,
        avg(i.total) as avg_order_value
    from invoice i
    cross join date_range d
    where i.invoice_date >= date_sub(
        d.latest_date, interval 60 day
    )
    and i.invoice_date <= d.latest_date
    group by sales_period
)
select
    sales_period,
    total_orders,
    total_customers,
    round(total_revenue, 2) as total_revenue,
    round(avg_order_value, 2) as avg_order_value
from campaign_sales
order by sales_period;

-- S9.
-- How would you approach this problem, if the objective and subjective
-- questions weren't given?
/* If the questions were not provided, I would start by understanding the business goal: 
finding out how promotional campaigns influence customer acquisition, customer retention, 
and overall sales.

My approach would be to:
Explore the database and identify relevant tables, such as customers, invoices, and campaign records.
Understand the available data, including customer purchase history, order dates, and sales details.
Choose key metrics, including new customers, repeat purchases, total revenue, and average order value.
Combine the relevant data to study customer purchases during and after campaigns.
Compare results across different campaign types to see which ones perform better.
Identify customer groups that respond well to promotional offers.
Check whether campaigns lead to more purchases or higher spending.
Look for changes in buying patterns and repeat purchase behaviour.
Use the findings to suggest ways to improve future marketing campaigns. */

-- S10.
-- How can you alter the "Albums" table to add a new column named
-- "ReleaseYear" of type INTEGER to store the release year of each album?
alter table album
add column ReleaseYear integer;

-- S11.
-- Chinook is interested in understanding the purchasing behavior of customers
-- based on their geographical location. They want to know the average
-- total amount spent by customers from each country, along with the number
-- of customers and the average number of tracks purchased per customer.
-- Write an SQL query to provide this information.
with customer_stats as (
    select
        c.customer_id,
        c.country,
        coalesce(cs.total_spent, 0) as total_spent,
        coalesce(ct.total_tracks, 0) as total_tracks
    from customer c
    left join (
        select
            customer_id,
            sum(total) as total_spent
        from invoice
        group by customer_id
    ) cs
        on c.customer_id = cs.customer_id
    left join (
        select
            i.customer_id,
            sum(il.quantity) as total_tracks
        from invoice i
        join invoice_line il
            on i.invoice_id = il.invoice_id
        group by i.customer_id
    ) ct
        on c.customer_id = ct.customer_id
)
select
    country,
    count(customer_id) as customers,
    round(avg(total_spent), 2) as avg_total_spent,
    round(avg(total_tracks), 2) as avg_tracks_per_customer
from customer_stats
group by country
order by country;

/* ===================================== END OF FILE ===================================== */
