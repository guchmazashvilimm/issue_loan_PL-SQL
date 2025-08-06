create or replace package loan_management_pack is
function check_client_limit(p_client_id number)
return number;

function get_client_current_debt(p_client_id number)
return number;

procedure insert_loan(
p_loan_id number,
p_client_id number,
p_loan_amount number
);

procedure update_loan_balance;
