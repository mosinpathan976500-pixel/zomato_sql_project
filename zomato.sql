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

-- check a null values in table 
select count(*) as Cou_Emp from customerse where customer_name is null or reg_date is null ;
select count(*) as Cou_res from restaurantes where restaurant_name is null or city is null or opening_hours is null;
select count(*) as Cou_ord from orderse where order_item is null or order_date is null or order_time is null or order_status is null or total_amount is null;
select count(*) as Cou_rid from riders where rider_name is null or sign_up is null;
select count(*) as Cou_del from deliveries where delivery_status is null or delivery_time is null;

-- -----------------------------------------------------#-----------------------------------------------
-- --------- Analysis & Reports---------

-- Q1. write a query to find the top 5 most frequently ordered dishes by customers called "Dev Das"  in the last 1 year
select 
	customer_name,dishes,Total_Orders 	
	from (select c.customer_id,c.customer_name,o.order_item as dishes,
	count(*) as Total_Orders,dense_rank()over
    (order by count(*) desc) as Rank_Ord from orderse o join 
	customerse c on c.customer_id = o.customer_id where 
    o.order_date >= current_date() - interval 1 Year and c.customer_name =
    'Dev Das' group by
     1,2,3 order by 1,4 desc ) as Table_1_ where Rank_Ord <=5;
   
   
-- Q2.Identify the time slotes during which the most orders are placed.based on 2-hours intervals

select 
	floor(extract(hour from order_time)/2)*2 as Sart_Time,
    floor(extract(hour from order_time)/2)*2 + 2 as end_Time,
    count(*) as Total_Orders 
from orderse
group by 1,2
order by 3 desc;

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
	r.city,r.restaurant_name ,sum(o.total_amount) as Total_Revenue ,rank() over(partition by r.city order by sum(o.total_amount)  desc)
    as Rank_is from orderse o join restaurantes r on r.restaurant_id = o.restaurant_id group by r.city,r.restaurant_name) 
    select * from Ranking_Table;