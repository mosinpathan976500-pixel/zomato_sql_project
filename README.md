SQL Project: Data Analysis for Zomato, a Food Delivery Company
Overview

This project uses MySQL to answer 20 business questions about customers, restaurants, orders, riders and deliveries for a Zomato-style food delivery business.

Skills Used

Joins, subqueries, CTEs, window functions (RANK, DENSE_RANK, LAG), aggregation, CASE expressions and date/time functions.

Database Schema
Table	Description	Key columns
customerse	Customers	customer_id (PK)
restaurantes	Restaurants	restaurant_id (PK)
orderse	Orders	order_id (PK), customer_id, restaurant_id (FK)
riders	Delivery riders	rider_id (PK)
deliveries	Deliveries	delivery_id (PK), order_id, rider_id (FK)
sql
create database zomato__db;
use zomato__db;

create table customerse (
    customer_id int primary key,
    customer_name varchar(90) not null,
    reg_date date not null
);

create table restaurantes (
    restaurant_id int primary key,
    restaurant_name varchar(50) not null,
    city varchar(70) not null,
    opening_hours varchar(65) not null
);

create table orderse (
    order_id int primary key,
    customer_id int,
    restaurant_id int,
    order_item varchar(65),
    order_date date,
    order_time time,
    order_status varchar(55),
    total_amount float,
    constraint fk_customers foreign key (customer_id) references customerse(customer_id),
    constraint fk_restaurantes foreign key (restaurant_id) references restaurantes(restaurant_id)
);

create table riders (
    rider_id int primary key,
    rider_name varchar(60),
    sign_up date
);

create table deliveries (
    delivery_id int primary key,
    order_id int,
    delivery_status varchar(50),
    delivery_time time,
    rider_id int,
    constraint fk_orderse foreign key (order_id) references orderse(order_id),
    constraint fk_riders foreign key (rider_id) references riders(rider_id)
);
Data Cleaning

Each table is checked for missing values:

sql
select count(*) from customerse where customer_name is null or reg_date is null;
select count(*) from restaurantes where restaurant_name is null or city is null or opening_hours is null;
select count(*) from orderse where order_item is null or order_date is null or order_time is null or order_status is null or total_amount is null;
select count(*) from riders where rider_name is null or sign_up is null;
select count(*) from deliveries where delivery_status is null or delivery_time is null;
Business Problems and Solutions
Q1. Top 5 dishes ordered by Dev Das in the last year
sql
select customer_name, dish, total_orders
from (
    select c.customer_id, c.customer_name, o.order_item as dish, count(*) as total_orders,
           dense_rank() over (order by count(*) desc) as rnk
    from orderse o
    join customerse c on c.customer_id = o.customer_id
    where o.order_date >= current_date - interval 1 year
      and c.customer_name = 'Dev Das'
    group by c.customer_id, c.customer_name, o.order_item
) t
where rnk <= 5
order by total_orders desc;
Q2. Busiest 2-hour time slots
sql
select floor(hour(order_time) / 2) * 2 as start_hour,
       floor(hour(order_time) / 2) * 2 + 2 as end_hour,
       count(*) as total_orders
from orderse
group by start_hour, end_hour
order by total_orders desc;
Q3. Average order value of customers with more than 750 orders
sql
select c.customer_id, c.customer_name,
       avg(o.total_amount) as avg_order_value,
       count(o.order_id) as total_orders
from orderse o
join customerse c on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name
having count(o.order_id) > 750;
Q4. Customers who spent more than 10,000
sql
select c.customer_id, c.customer_name, sum(o.total_amount) as total_spent
from orderse o
join customerse c on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name
having sum(o.total_amount) > 10000;
Q5. Orders placed but not delivered
sql
select r.restaurant_name, count(o.order_id) as not_delivered
from orderse o
join restaurantes r on r.restaurant_id = o.restaurant_id
left join deliveries d on d.order_id = o.order_id
where d.delivery_id is null
group by r.restaurant_name
order by not_delivered desc;
Q6. Restaurant revenue ranking within each city (last year)
sql
select r.city, r.restaurant_name, sum(o.total_amount) as total_revenue,
       rank() over (partition by r.city order by sum(o.total_amount) desc) as city_rank
from orderse o
join restaurantes r on r.restaurant_id = o.restaurant_id
where o.order_date >= current_date - interval 1 year
group by r.city, r.restaurant_name;
Q7. Most popular dish in each city
sql
select city, dish, total_orders
from (
    select r.city, o.order_item as dish, count(o.order_id) as total_orders,
           rank() over (partition by r.city order by count(o.order_id) desc) as rnk
    from orderse o
    join restaurantes r on r.restaurant_id = o.restaurant_id
    group by r.city, o.order_item
) t
where rnk = 1;
Q8. Customers who ordered in 2023 but not in 2024
sql
select distinct c.customer_id, c.customer_name
from customerse c
join orderse o on c.customer_id = o.customer_id
where year(o.order_date) = 2023
  and not exists (
      select 1 from orderse o2
      where o2.customer_id = c.customer_id and year(o2.order_date) = 2024
  );
Q9. Undelivered order rate per restaurant, 2023 vs 2024
sql
with yearly as (
    select o.restaurant_id, year(o.order_date) as yr,
           round(sum(d.delivery_id is null) * 100.0 / count(*), 2) as cancel_rate
    from orderse o
    left join deliveries d on o.order_id = d.order_id
    where year(o.order_date) in (2023, 2024)
    group by o.restaurant_id, year(o.order_date)
)
select restaurant_id,
       max(case when yr = 2023 then cancel_rate end) as rate_2023,
       max(case when yr = 2024 then cancel_rate end) as rate_2024
from yearly
group by restaurant_id;
Q10. Average delivery time per rider (minutes)
sql
select d.rider_id, round(avg(mod(time_to_sec(d.delivery_time) - time_to_sec(o.order_time) + 86400, 86400) / 60), 2) as avg_minutes
from orderse o
join deliveries d on o.order_id = d.order_id
where d.delivery_status = 'Delivered'
group by d.rider_id;
Q11. Monthly growth in delivered orders per restaurant
sql
with monthly as (
    select o.restaurant_id, date_format(o.order_date, '%Y-%m') as order_month,
           count(o.order_id) as orders_count
    from orderse o
    join deliveries d on o.order_id = d.order_id
    where d.delivery_status = 'Delivered'
    group by o.restaurant_id, order_month
), with_prev as (
    select restaurant_id, order_month, orders_count,
           lag(orders_count) over (partition by restaurant_id order by order_month) as prev_count
    from monthly
)
select restaurant_id, order_month, prev_count, orders_count,
       round((orders_count - prev_count) * 100.0 / nullif(prev_count, 0), 2) as growth_pct
from with_prev
order by restaurant_id, order_month;
Q12. Customer segmentation: Gold or Silver
sql
select customer_id, sum(total_amount) as total_spent, count(order_id) as total_orders,
       case when sum(total_amount) > (select avg(total_amount) from orderse)
            then 'Gold' else 'Silver' end as category
from orderse
group by customer_id;
Q13. Rider monthly earnings (8% of delivered order value)
sql
select d.rider_id, date_format(o.order_date, '%Y-%m') as order_month,
       sum(o.total_amount) as revenue,
       round(sum(o.total_amount) * 0.08, 2) as earnings
from orderse o
join deliveries d on o.order_id = d.order_id
where d.delivery_status = 'Delivered'
group by d.rider_id, order_month
order by d.rider_id, order_month;
Q14. Rider star ratings by delivery time
sql
select rider_id, stars, count(*) as total_ratings
from (
    select rider_id,
           case when minutes < 15 then '5 Star'
                when minutes <= 20 then '4 Star'
                else '3 Star' end as stars
    from (
        select d.rider_id, mod(time_to_sec(d.delivery_time) - time_to_sec(o.order_time) + 86400, 86400) / 60 as minutes
        from orderse o
        join deliveries d on o.order_id = d.order_id
        where d.delivery_status = 'Delivered'
    ) t1
) t2
group by rider_id, stars
order by rider_id, stars desc;
Q15. Peak order day for each restaurant
sql
select restaurant_name, day_name, total_orders
from (
    select r.restaurant_name, dayname(o.order_date) as day_name, count(o.order_id) as total_orders,
           rank() over (partition by r.restaurant_name order by count(o.order_id) desc) as rnk
    from orderse o
    join restaurantes r on o.restaurant_id = r.restaurant_id
    group by r.restaurant_name, day_name
) t
where rnk = 1
order by restaurant_name;
Q16. Total revenue per customer
sql
select c.customer_id, c.customer_name, sum(o.total_amount) as total_revenue
from orderse o
join customerse c on o.customer_id = c.customer_id
group by c.customer_id, c.customer_name;
Q17. Month-over-month sales trend
sql
select year(order_date) as order_year, month(order_date) as order_month,
       sum(total_amount) as total_sales,
       lag(sum(total_amount)) over (order by year(order_date), month(order_date)) as prev_month_sales
from orderse
group by order_year, order_month
order by order_year, order_month;
Q18. Fastest and slowest riders
sql
with rider_avg as (
    select d.rider_id, avg(mod(time_to_sec(d.delivery_time) - time_to_sec(o.order_time) + 86400, 86400) / 60) as avg_minutes
    from orderse o
    join deliveries d on o.order_id = d.order_id
    where d.delivery_status = 'Delivered'
    group by d.rider_id
)
select rider_id, round(avg_minutes, 2) as avg_minutes
from rider_avg
where avg_minutes = (select min(avg_minutes) from rider_avg)
   or avg_minutes = (select max(avg_minutes) from rider_avg);
Q19. Seasonal demand for dishes
sql
select order_item,
       case when month(order_date) between 4 and 6 then 'Spring'
            when month(order_date) between 7 and 9 then 'Summer'
            else 'Winter' end as season,
       count(order_id) as total_orders
from orderse
group by order_item, season
order by order_item, total_orders desc;

Q20. City revenue ranking for 2023

sql
select r.city, sum(o.total_amount) as total_revenue,
       rank() over (order by sum(o.total_amount) desc) as city_rank
from orderse o
join restaurantes r on o.restaurant_id = r.restaurant_id
where year(o.order_date) = 2023
group by r.city;
How to Run
Run the table creation statements in MySQL 8.0 or later.
Import your data in this order: customers, restaurants, orders, riders, deliveries.
Run the queries. Q1 and Q6 look at the last year from today, so they return nothing if the data is older than that.


Mosin Pathan
