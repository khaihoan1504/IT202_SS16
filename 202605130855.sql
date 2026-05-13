drop database if exists it202_ss16;
create database it202_ss16;
use it202_ss16;

create table Vehicles (
	vehicle_id varchar(10) primary key,
	vehicle_name varchar(100) not null,
	vehicle_type varchar(20) not null,
	daily_rate decimal(18,2) check(daily_rate > 0) not null,
	status varchar(20) default('Available')
);

create table Clients (
	client_id varchar(10) primary key,
	full_name varchar(100) not null,
	citizen_id varchar(20) unique null,
	phone_number varchar(20) unique null,
	register_date date default(now())
);

create table Rentals (
	rental_id varchar(10) primary key,
	client_id varchar(10) not null,
	vehicle_id varchar(10) not null,
	start_date	date not null,
	expected_return_date date not null,
	total_amount decimal(18,2) not null,
	status varchar(20) default('Active'),
    foreign key (client_id) references Clients(client_id),
    foreign key (vehicle_id) references Vehicles(vehicle_id)
);

create table Payments (
	payment_id varchar(10) primary key,
	rental_id varchar(10) not null,
	payment_date date not null,
	amount decimal(18,2) not null check(amount > 0),
	method varchar(20) not null,
    foreign key (rental_id) references Rentals(rental_id)
);

create table Maintenance_Logs (
	log_id int primary key auto_increment,
	vehicle_id varchar(10) not null,
	description text not null,
	maintenance_date date not null,
	cost decimal(18,2) default(0) check(cost >= 0),
    foreign key (vehicle_id) references Vehicles(vehicle_id)
);

insert into Vehicles (vehicle_id, vehicle_name, vehicle_type, daily_rate, status) VALUES
('V001', 'Toyota Vios', 'Sedan', 700000, 'Available'),
('V002', 'Hyundai Tucson', 'SUV', 1200000, 'Rented'),
('V003', 'Ford Transit', 'Van', 1800000, 'Available'),
('V004', 'Mazda CX5', 'SUV', 1300000, 'Maintenance'),
('V005', 'Kia Morning', 'Hatchback', 500000, 'Available');

insert into Clients (client_id, full_name, citizen_id, phone_number, register_date) VALUES
('C001', 'Nguyen Van An', '001199900001', '0901112223', '2024-01-15'),
('C002', 'Tran Thi Bich', '001198800002', '0988877766', '2024-06-20'),
('C003', 'Le Hoang Nam', '001200000003', '0903334445', '2025-03-10'),
('C004', 'Nguyen Minh Duc', '001199500004', '0355556667', '2023-12-05'),
('C005', 'Pham Thu Ha', '001200100005', '0779998881', '2026-01-01');

insert into Rentals (rental_id, client_id, vehicle_id, start_date, expected_return_date, total_amount, status) VALUES
('R001', 'C001', 'V002', '2025-01-10', '2025-01-15', 6000000, 'Active'),
('R002', 'C002', 'V001', '2025-02-05', '2025-02-08', 2100000, 'Completed'),
('R003', 'C003', 'V003', '2025-03-12', '2025-03-15', 5400000, 'Completed'),
('R004', 'C004', 'V005', '2024-12-20', '2024-12-22', 1000000, 'Completed'),
('R005', 'C005', 'V004', '2026-01-05', '2026-01-10', 6500000, 'Cancelled');

insert into Payments (payment_id, rental_id, payment_date, amount, method) VALUES
('P001', 'R002', '2025-02-08', 2100000, 'Cash'),
('P002', 'R003', '2025-03-15', 5400000, 'Transfer'),
('P003', 'R004', '2024-12-22', 1000000, 'Card'),
('P004', 'R001', '2025-01-10', 3000000, 'Transfer'),
('P005', 'R005', '2026-01-05', 2000000, 'Cash');

insert into Maintenance_Logs (log_id, vehicle_id, description, maintenance_date, cost) VALUES
(1, 'V004', 'Bao duong dong co', '2025-12-01', 1500000),
(2, 'V001', 'Thay dau may', '2023-11-15', 300000),
(3, 'V003', 'Kiem tra phanh', '2024-05-20', 700000),
(4, 'V005', 'Ve sinh noi that', '2023-10-10', 200000),
(5, 'V002', 'Sua dieu hoa', '2025-01-05', 900000);

set sql_safe_updates = 0;

-- update 
update Vehicles
set daily_rate = daily_rate * 1.1
where vehicle_type = 'SUV';

-- delete
delete from Maintenance_logs
where cost < 500000 and maintenance_date < '2024-01-01';

-- phan 2
-- c1
select *
from Rentals
where start_date between '2025-01-01' and '2025-03-31';

-- c2
select full_name, phone_number
from Clients
where full_name like 'Nguyen%'
  and register_date < '2025-01-01';
  
-- c3
select *
from payments 
order by amount desc
limit 4 offset 2;

-- phan 3
-- c1
select v.vehicle_name, v.vehicle_type, r.start_date, r.total_amount
from vehicles v
left join rentals r on v.vehicle_id = r.vehicle_id;

-- c2
select c.client_id, sum(r.total_amount)
from clients c
left join rentals r on c.client_id = r.client_id
group by c.client_id
having sum(r.total_amount) > 20000000;

-- c3
select v.vehicle_type, count(r.vehicle_id)
from vehicles v
join rentals r on v.vehicle_id = r.vehicle_id
group by v.vehicle_type
order by count(r.vehicle_id) desc
limit 1;

-- phan 4: 
-- c1
create index idx_rental_dates on Rentals(start_date, expected_return_date);

-- c2
create view vw_vehicle_status_summary as
select v.vehicle_name, v.vehicle_type, count(r.vehicle_id), sum(r.total_amount)
from vehicles v
join rentals r on r.vehicle_id = v.vehicle_id
group by r.vehicle_id;

-- phan 5
-- c1

delimiter //

create trigger trg_after_payment_insert
after insert on Payments
for each row
begin
	update Rentals 
    set status = 'Completed'
    where rental_id = new.rental_id;
    
    update vehicles
    set status = 'Available'
    where vehicle_id in (select vehicle_id
                         from rentals
                         where rental_id = new.rental_id);
end //

-- c2
create trigger trg_prevent_delete_active_client
before delete on clients
for each row
begin
	if old.client_id in (select client_id 
                         from rentals
                         where status = 'Active')
	then 
		signal sqlstate '45000' 
        set message_text = 'Lỗi: Không xóa được khách hàng này!';
	end if;
end //

delimiter ;
