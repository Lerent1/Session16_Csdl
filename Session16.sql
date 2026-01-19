create database Session16;
use Session16;

create table customers (
  customer_id int auto_increment primary key,
  customer_name varchar(100) not null,
  phone varchar(20) not null unique,
  address varchar(255)
);

create table products (
  product_id int auto_increment primary key,
  product_name varchar(100) not null unique,
  price decimal(10,2) not null,
  quantity int not null check (quantity >= 0),
  category varchar(50) not null
);

create table employees (
  employee_id int auto_increment primary key,
  employee_name varchar(100) not null,
  birthday date,
  position varchar(50) not null,
  salary decimal(10,2) not null,
  revenue decimal(10,2) default 0
);

create table orders (
  order_id int auto_increment primary key,
  customer_id int,
  employee_id int,
  order_date datetime default current_timestamp,
  total_amount decimal(10,2) default 0,
  foreign key (customer_id) references customers(customer_id),
  foreign key (employee_id) references employees(employee_id)
);

create table orderdetails (
  order_detail_id int auto_increment primary key,
  order_id int,
  product_id int,
  quantity int not null check (quantity > 0),
  unit_price decimal(10,2) not null,
  foreign key (order_id) references orders(order_id),
  foreign key (product_id) references products(product_id)
);

-- Cau3
alter table customers
add email varchar(100) not null unique;

alter table employees
drop column birthday;

-- Cau4
insert into customers(customer_name, phone, address, email) values
('Nguyen Van A','0901111111','Ha Noi','a@gmail.com'),
('Tran Van B','0902222222','Da Nang','b@gmail.com'),
('Le Thi C','0903333333','HCM','c@gmail.com'),
('Pham Van D','0904444444','Hue','d@gmail.com'),
('Hoang Thi E','0905555555','Hai Phong','e@gmail.com');

insert into products(product_name, price, quantity, category) values
('Laptop HP',1500,200,'Laptop'),
('Mouse Logitech',25,500,'Phu kien'),
('Keyboard',45,300,'Phu kien'),
('Monitor Dell',250,150,'Man hinh'),
('Laptop Asus',1300,100,'Laptop');

insert into employees(employee_name, position, salary) values
('Nguyen Sale 1','Sales',800),
('Nguyen Sale 2','Sales',850),
('Tran Manager','Manager',1500),
('Le Staff','Staff',600),
('Ho Admin','Admin',700);

insert into orders(customer_id, employee_id) values
(1,1),(2,2),(3,1),(1,3),(4,2);

insert into orderdetails(order_id, product_id, quantity, unit_price) values
(1,1,2,1500),
(1,2,5,25),
(2,3,3,45),
(3,4,2,250),
(4,1,1,1500);

-- Cau5
select customer_id, customer_name, email, phone, address
from customers;

update products
set product_name = 'Laptop Dell XPS',
    price = 99.99
where product_id = 1;

select o.order_id, c.customer_name, e.employee_name,
       o.total_amount, o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id;

select c.customer_id, c.customer_name,
       count(o.order_id) as total_orders
from customers c
left join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name;

select e.employee_id, e.employee_name,
       sum(o.total_amount) as revenue
from employees e
join orders o on e.employee_id = o.employee_id
where year(o.order_date) = year(curdate())
group by e.employee_id, e.employee_name;

select p.product_id, p.product_name,
       sum(od.quantity) as total_quantity
from orderdetails od
join products p on od.product_id = p.product_id
join orders o on od.order_id = o.order_id
where month(o.order_date) = month(curdate())
  and year(o.order_date) = year(curdate())
group by p.product_id, p.product_name
having total_quantity > 100
order by total_quantity desc;

select c.customer_id, c.customer_name
from customers c
left join orders o on c.customer_id = o.customer_id
where o.order_id is null;

select *
from products
where price > (select avg(price) from products);

select c.customer_id, c.customer_name,
       sum(o.total_amount) as total_spent
from customers c
join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name
having total_spent = (
  select max(t.total_spent)
  from (
    select sum(total_amount) as total_spent
    from orders
    group by customer_id
  ) t
);

-- Cau8
create view view_order_list as
select o.order_id, c.customer_name, e.employee_name,
       o.total_amount, o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id
order by o.order_date desc;

create view view_order_detail_product as
select od.order_detail_id, p.product_name,
       od.quantity, od.unit_price
from orderdetails od
join products p on od.product_id = p.product_id
order by od.quantity desc;

-- Cau09
delimiter $$

create procedure proc_insert_employee(
  in p_name varchar(100),
  in p_position varchar(50),
  in p_salary decimal(10,2),
  out p_employee_id int
)
begin
  insert into employees(employee_name, position, salary)
  values(p_name, p_position, p_salary);

  set p_employee_id = last_insert_id();
end$$

delimiter ;

delimiter $$

create procedure proc_get_orderdetails(
  in p_order_id int
)
begin
  select * from orderdetails
  where order_id = p_order_id;
end$$

delimiter ;

delimiter $$

create procedure proc_cal_total_amount_by_order(
  in p_order_id int,
  out p_total_product int
)
begin
  select count(distinct product_id)
  into p_total_product
  from orderdetails
  where order_id = p_order_id;
end$$

delimiter ;

-- Cau10
delimiter $$

create trigger trigger_after_insert_order_details
before insert on orderdetails
for each row
begin
  declare stock int;

  select quantity into stock
  from products
  where product_id = new.product_id;

  if stock < new.quantity then
    signal sqlstate '45000'
    set message_text = 'Số lượng sản phẩm trong kho không đủ';
  else
    update products
    set quantity = quantity - new.quantity
    where product_id = new.product_id;
  end if;
end$$

delimiter ;

-- Cau11
delimiter $$

create procedure proc_insert_order_details(
  in p_order_id int,
  in p_product_id int,
  in p_quantity int,
  in p_price decimal(10,2)
)
begin
  declare exit handler for sqlexception
  begin
    rollback;
    signal sqlstate '45000'
    set message_text = 'Có lỗi xảy ra, rollback transaction';
  end;

  start transaction;

  if not exists (select 1 from orders where order_id = p_order_id) then
    signal sqlstate '45000'
    set message_text = 'không tồn tại mã hóa đơn';
  end if;

  insert into orderdetails(order_id, product_id, quantity, unit_price)
  values(p_order_id, p_product_id, p_quantity, p_price);

  update orders
  set total_amount = total_amount + (p_quantity * p_price)
  where order_id = p_order_id;

  commit;
end$$

delimiter ;