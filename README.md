SQL Project: Data Analysis for Zomato, a Food Delivery Company
Overview

This project uses MySQL to answer 20 business questions about customers, restaurants, orders, riders and deliveries for a Zomato-style food delivery business.

Skills Used

Joins, subqueries, CTEs, window functions (RANK, DENSE_RANK, LAG), aggregation, CASE expressions and date/time functions.

create database zomato__db;
use zomato__db;

create table customerse(
customer_id int primary key,	
customer_name varchar(90) not null,
reg_date date not null
);

create table restaurantes(
restaurant_id int primary key,
restaurant_name	varchar(50) not null,
city varchar(70) not null,
opening_hours varchar(65) not null
);

create table orderse(
order_id int primary key,
customer_id	int , -- this is Coming from cx table
restaurant_id int ,-- this is coming from restaurantes rable
order_item	varchar(65) ,
order_date	date,
order_time	time,
order_status varchar(55),
total_amount float
);
-- adding FK Constrint-- 
alter table orderse add constraint fk_customers foreign key (customer_id) references customerse(customer_id);

alter table orderse add constraint fk_restaurantes foreign key (restaurant_id) references restaurantes(restaurant_id);

create table riders(
rider_id int primary key,
rider_name	varchar(60),
sign_up date  
);

drop table if exists deliveries;
create table deliveries (
delivery_id int primary key,
order_id int,
delivery_status varchar(50)	,
delivery_time time,
rider_id int,
constraint fk_orderse foreign key (order_id) references orderse(order_id),
constraint fk_riders foreign key (rider_id) references  riders(rider_id)
);
select * from customerse;
select * from restaurantes;
select * from orderse;
select * from riders;
select * from deliveries;

-- check a null values in a table 
select count(*) as Cou_Emp from customerse where customer_name is null or reg_date is null ;
select count(*) as Cou_res from restaurantes where restaurant_name is null or city is null or opening_hours is null;
select count(*) as Cou_ord from orderse where order_item is null or order_date is null or order_time is null or order_status is null or total_amount is null;
select count(*) as Cou_rid from riders where rider_name is null or sign_up is null;
select count(*) as Cou_del from deliveries where delivery_status is null or delivery_time is null;

-- -----------------------------------------------------#-----------------------------------------------
-- --------- Analysis & Reports---------

-- Q1. write a query to find the top 5 most frequently ordered dishes by customers called "Dev Das"  in the last 1 year
select 
	customer_name,dishes,Total_Orders from (select c.customer_id,c.customer_name,o.order_item as dishes,count(*) as Total_Orders,dense_rank()
    over(order by count(*) desc) as Rank_Ord from orderse o join customerse c on c.customer_id = o.customer_id where o.order_date >= current_date
    () - interval 1 Year and c.customer_name ='Dev Das' group by 1,2,3 order by 1,4 desc ) as Table_1_ where Rank_Ord <=5;
   
-- Q2.Identify the time slotes during which the most orders are placed.based on 2-hours intervals
select 
	floor(extract(hour from order_time)/2)*2 as Sart_Time,floor(extract(hour from order_time)/2)*2 + 2 as end_Time,count(*) as Total_Orders 
    from orderse group by 1,2 order by 3 desc;

-- Q3.find the average order value per customer who placed more than 750 orders.

select 
	o.customer_id,c.customer_name,avg(o.total_amount) as Avg_Amont,count(o.order_id) as Total_Orders from orderse o inner join customerse c 
    on c.customer_id = o.customer_id group by o.customer_id  having avg(o.total_amount) >= 750;
    
-- Q4.list the customers who have spent more than 10k in total on food orders 

select
	o.customer_id,c.customer_name,sum(o.total_amount) as Total_Amont,count(o.order_id) as Total_Orders from orderse o inner join customerse c
    on c.customer_id = o.customer_id group by o.customer_id having sum(o.total_amount) >= 10000;
    
-- Q5.write a query to find orders that were placed but not delivered.

select
	r.restaurant_name,count(o.order_id) as Not_Delivered_Orders from orderse o left join restaurantes r on r.restaurant_id = o.restaurant_id 
    left join deliveries d on d.order_id = o.order_id where d.delivery_id is null group by r.restaurant_name order by 2 desc;

-- Q6 rank  restaurants by their total revenue from the last  year, including their name

with Ranking_Table as 
(select 
	r.city,r.restaurant_name ,sum(o.total_amount) as Total_Revenue ,rank() over(partition by r.city order by sum(o.total_amount) desc)
    as Rank_is from orderse o join restaurantes r on r.restaurant_id = o.restaurant_id where o.order_date >= current_date - interval 1 
    year group by r.city,r.restaurant_name) select * from Ranking_Table where Rank_is  = 1;
    
-- Q7 identify the most popular dish in each city based on the number of orders.

select
 * from	(select r.city,o.order_item as Dish,count(order_id) as Total_Orders,rank()over(partition by r.City order by count(order_id) desc) 
	as Rank_Each_City from orderse o join restaurantes r on r.restaurant_id = o.restaurant_id group by 1,2) as First_Tab where Rank_Each_City = 1;

-- Q8 find customers who haven't placed an orders in 2024 but did in 2023

select 
	distinct c.customer_id,c.customer_name from customerse c join orderse o on c.customer_id = o.customer_id  where extract(year from 
	o.order_date) = 2023 and c.customer_id not in (select distinct o2.customer_id from orderse o2 where extract(year from o2.order_date) =2024);

-- Q9 calculate and compare the orders cancellaton rate fro each restaurant between the current year and the previous year

with cancel_ratio_23 as (
select
 o.restaurant_id,count(o.order_id) as Total_orders,count(case when d.delivery_id is null then 1 end) as Not_Delivered from orderse o left join deliveries d on o.order_id = d.order_id where extract(year from o.order_date) = 2023),cancel_ratio_24 as(select o.restaurant_id ,count(o.order_id) as Total_Orders,count(case when d.delivery_id is null then 1 end ) as  Not_Delivered from orderse o left join deliveries d on o.order_id = d.order_id where extract(year from o.order_date) = 2024 group by  o.restaurant_id ),last_year_data as( select restaurant_id,Total_Orders,Not_Delivered,round((Not_Delivered::numeric/Total_Orders::numeric)* 100,2) as Cancel_Ration from cancel_ratio_23),current_year_Data as( select restaurant_id,Total_Orders,Not_Delivered,round((Not_Delivered::numeric/Total_Orders::numeric)* 100,2) as Cancel_Ration from cancel_ratio_24) select c.restaurant_id,c.cancel_ratio,l.cancel_ratio from current_year c join last_year_data l on c.restaurant_id = l.restaurant_id;

-- Q10 rider avgrage  delivery time : determine each rider's avegrage delivery time
select
	o.order_id, o.order_time,d.delivery_time,mod(time_to_sec(d.delivery_time) -time_to_sec(o.order_time) + 86400, 86400/2 )as time_difference_in_sec
	from orderse o join deliveries d on o.order_id = d.order_id where d.delivery_status = 'Delivered';

-- Q11 calcuate each restaurant's growth ratio based on the total number of delivered orders since it's joining

with  growth_ratio as (
select
	 o.restaurant_id,date_format(o.order_date, '%Y-%m') as months,count(o.order_id) as cr_month_orders,lag(COUNT(o.order_id), 1) 
	over(partition by o.restaurant_id order by date_format(o.order_date, '%Y-%m')) as prev_month_orders from  orderse o join deliveries d  
	on o.order_id = d.order_id where d.delivery_status = 'Delivered'group by o.restaurant_id, date_format(o.order_date, '%Y-%m'))select restaurant_id,
	months,prev_month_orders,cr_month_orders,round((cr_month_orders - prev_month_orders) * 100.0 / nullif(prev_month_orders, 0), 2) as 
	growth_ratio_pct from growth_ratio order by restaurant_id, months;

-- Q12 customer segmentation : segment customers inot 'gold' or 'silver' groups based on theird Total sepending compared to the avgage order values (Aov) .if a customer's total spends exceeds the aov, labe them as 'Gold; otherwise ,label,them as ;Silvers,
select 
	customer_id,sum(total_amount) as Total_spent,count(order_id) as Total_orders,case when sum(total_amount) > (select avg(total_amount) from 
	orderse ) then 'Gold' else 'silver' end as cx_Category from orderse group by customer_id ;

-- Q13 calculate each rider's total monthly earinngs ,assuming they earn 8% of the order amount 

select 
	d.rider_id,date_format(o.order_date,'%Y-%m') as Months,sum(total_amount) as Revenue,sum(total_amount) *0.08 as Riders_earning from orderse
	o join deliveries d on o.order_id = d.order_id group by d.rider_id, Months order by d.rider_id, Months;
 
-- Q14 rider ratings  find the number of 5-star,4-star and 3-star,rating each rider has riders receive this rating based on delivery time .if orders are  delivery less than 15 minunts of order received time the rider get 5 dtar reing
select
	 rider_id ,Del_Star,count(*) as Total_Stars from (select rider_id ,delivery_took_time, case when delivery_took_time < 15 then '5 Star' when 
	 delivery_took_time between 15 and 20 then '4 Star' else '3 Star' end  as Del_Star from (select o.order_id,o.order_time ,d.delivery_time,d.
	 rider_id,mod(time_to_sec(d.delivery_time) - time_to_sec(o.order_time )+ 86400, 86400) / 60 as delivery_took_time  from orderse o inner join 
	 deliveries d on o.order_id = d.order_id where delivery_status = 'Delivered') as Table_1) as Table_2 group by 1,2 order by 1,3;

-- Q15 analyze order frequency per day of the week and identify the peak day for restaurant 

select 
	* from (select r.restaurant_name,dayname(o.order_date) as days ,count(o.order_id) as Total_Orders,rank()over(partition by r.restaurant_name 
	order by count(o.order_id )desc) as Rank_Name from orderse o join restaurantes r on o.restaurant_id = r.restaurant_id group by r.restaurant_name,
	 DAYNAME(o.order_date) order by r.restaurant_name,days ,Total_Orders desc )as T1 where Rank_Name = 1;

-- Q16 calculte the total revenue generated by each customer over all thir orders
select
	 c.customer_id,c.customer_name,sum(o.total_amount) as Total_Revenue from orderse o join customerse c on o.customer_id = c.customer_id group by
	 customer_id,customer_name;

-- Q 17  identify salaes trendsby comparing each month's total sales to the previouse month
select
	 extract(year from order_date) as Year_D,extract(month from order_date) as Months_D ,sum(total_amount) as Total_Sale,lag(sum(total_amount),1) 
	 over(order by extract(year from order_date),extract(month from order_date))as Prec_mont_Sales from orderse group by Year_D,Months_D;

-- Q18 evaluate rider efficiency by detetmini gaverage delivery time and identifiying those withthe lowest and highest avgesets
with new_table as
(select 
	d.rider_id,mod(time_to_sec(d.delivery_time) - time_to_sec(o.order_time) + 86400, 86400) / 60 as time_deliver from orderse o join 
	deliveries d on o.order_id = d.order_id where d.delivery_status = 'Delivered' ), riders_time as (select rider_id,avg(time_deliver) as avg_time 
	from new_table group by rider_id)select min(avg_time) AS lowest_avg_time, max(avg_time) as highest_avg_time from riders_time;

-- Q19 track the popularity of specific order items over time and identify seasonal demand spikes

select 
	order_item,seasons,count(order_id) as Total_orders from (select *,extract(month from order_date ) as Month,case when extract(month from order_date)
	 between 4 and 6 then 'Spring' when extract(month from order_date) > 6 and extract(month from order_date) < 9 then'Summer' else 'Winter' end  
	 as seasons from orderse ) as Table1 group by  order_item,seasons;
     
-- Q20 rank each city based on the total revenue for las year 2023

select
	 r.city ,sum(total_amount) as Total_rev ,rank()over(order by sum(total_amount) desc) as City_Rank from orderse o join restaurantes r on
	 o.restaurant_id = r.restaurant_id group by r.city;



