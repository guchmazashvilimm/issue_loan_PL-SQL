--
create or replace package body loan_management_pack is

function check_client_limit(p_client_id number) return number is
--
cursor c_limit is
select approved_limit
from loan_limits
where client_id = p_client_id
and rownum = 1;
--
v_limit number;
begin
open c_limit;
fetch c_limit
into v_limit;

if c_limit%notfound then
close c_limit;
raise_application_error(-20002, 'Client not found');
end if;

close c_limit;

return v_limit;
end check_client_limit;
--
function get_client_current_debt(p_client_id number) return number is
cursor c_sum is
select nvl(sum(balance), 0)
from loans
where client_id = p_client_id
and status = 'A';

v_loan_sum number;
begin
open c_sum;
fetch c_sum
into v_loan_sum;
if v_loan_sum = 0 then
close c_sum;
raise_application_error(-20002, 'Client not found');
end if;

close c_sum;
return v_loan_sum;
end get_client_current_debt;
--
procedure insert_loan(p_loan_id number,
p_client_id number,
p_loan_amount number) is
cursor c_client_status is
select status from clients where client_id = p_client_id;

cursor c_limit is
select approved_limit from loan_limits where client_id = p_client_id;

v_client_status varchar2(1);
v_limit number;
v_current_debt number;
begin
open c_client_status;
fetch c_client_status
into v_client_status;
if c_client_status%notfound then
close c_client_status;
raise_application_error(-20002, 'client not found');
end if;
close c_client_status;

if v_client_status != 'A' then
raise_application_error(-20002, 'client not found');
end if;

open c_limit;
fetch c_limit
into v_limit;
if c_limit%notfound then
close c_limit;
raise_application_error(-20001, 'limit exceeded');
end if;
close c_limit;

v_current_debt := get_client_current_debt(p_client_id);

if v_current_debt + p_loan_amount > v_limit then
raise_application_error(-20001, 'limit exceeded');
end if;

insert into loans
(loan_id, client_id, loan_amount, balance, next_due_date, status)
values
(p_loan_id,
p_client_id,
p_loan_amount,
p_loan_amount,
sysdate + 30,
'A');

end insert_loan;
--
procedure update_loan_balance is
begin
for i in (select loan_id, loan_amount, balance, next_due_date, status
from loans
where next_due_date = trunc(sysdate)
and status = 'A') loop
declare
v_old_balance number := i.balance;
v_old_status char(1) := i.status;
v_new_balance number;
v_new_status char(1) := i.status;
v_new_next_due_date date;
begin
v_new_balance := i.balance - (i.loan_amount * 0.1);

if v_new_balance <= 0 then
v_new_balance := 0;
v_new_status := 'C';
v_new_next_due_date := null;
else
v_new_next_due_date := add_months(i.next_due_date, 1);
end if;

insert into loan_changes_log
(log_id, loan_id, old_balance, old_status, change_date)
values
(loan_changes_log_seq.nextval,
i.loan_id,
v_old_balance,
v_old_status,
sysdate);

update loans
set balance = v_new_balance,
status = v_new_status,
next_due_date = v_new_next_due_date
where loan_id = i.loan_id;
end;
end loop;
end update_loan_balance;
--
end loan_management_pack;
--

--check client limit
declare
v_res number;
begin
v_res := guchmazashsvili.loan_management_pack.check_client_limit(p_client_id => 1);
dbms_output.put_line('limit: ' || v_res);
end;
--If client does not exists
declare
v_res number;
begin
v_res := guchmazashsvili.loan_management_pack.check_client_limit(p_client_id => 99);
dbms_output.put_line('limit: ' || v_res);
end;


--get client current debt
declare
v_debt number;
begin
v_debt := guchmazashsvili.loan_management_pack.get_client_current_debt(p_client_id => 2);
dbms_output.put_line('current debt: ' || v_debt);
end;
--If it does not exists

declare
v_debt number;
begin
v_debt := guchmazashsvili.loan_management_pack.get_client_current_debt(p_client_id => 77);
dbms_output.put_line('current debt: ' || v_debt);
end;

--insert_loan
declare
v_loan_id number := 101;
v_client_id number := 1;
v_loan_amount number := 500;
begin
guchmazashsvili.loan_management_pack.insert_loan(
p_loan_id => v_loan_id,
p_client_id => v_client_id,
p_loan_amount => v_loan_amount
);
end;

--If it does not exists
declare
v_loan_id number := 101;
v_client_id number := 99;
v_loan_amount number := 500;
begin
guchmazashsvili.loan_management_pack.insert_loan(
p_loan_id => v_loan_id,
p_client_id => v_client_id,
p_loan_amount => v_loan_amount
);
end;

select * from loans where next_due_date = trunc(sysdate) and status = 'A';

begin
guchmazashsvili.loan_management_pack.update_loan_balance;
end;