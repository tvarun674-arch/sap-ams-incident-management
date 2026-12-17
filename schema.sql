create table if not exists cases(id integer primary key,
fault integer not null check(fault>=0),
priority integer not null check(priority>=0),
age_minutes integer not null check(age_minutes>=0),
resolution_minutes integer not null check(resolution_minutes>=0));
create table if not exists changes(stamp text, case_id int, action text, payload text);
create trigger if not exists log_insert after insert on cases
begin
  insert into changes values(datetime('now'),new.id,'insert',json_array(new.fault,new.priority,new.age_minutes,new.resolution_minutes));
end;
create trigger if not exists log_update after update on cases
begin
  insert into changes values(datetime('now'),new.id,'update',json_array(new.fault,new.priority,new.age_minutes,new.resolution_minutes));
end;
create view if not exists report as
with tickets as (select *,case priority when 1 then 60 when 2 then 240 when 3 then 480 else 1440 end target,case fault when 1 then 'FI' when 2 then 'MM' when 3 then 'SD' else 'Integration' end team from cases)
select *,target-coalesce(nullif(resolution_minutes,0),age_minutes) remaining,
case when resolution_minutes>target then 'Resolved late' when resolution_minutes>0 then 'Resolved' when age_minutes>target then 'Escalate' else 'Open' end status,
count(*) over(partition by fault) occurrences from tickets;
