begin;

-- Run before deploying the client that calls complete_appointment.
create or replace function public.preserve_completed_appointments()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  completed jsonb;
begin
  select jsonb_object_agg(item->>'id', item)
  into completed
  from jsonb_array_elements(old.data->'appointments') as entries(item)
  where item->>'status' = 'ทำแล้ว' and item->>'id' is not null;

  if completed is not null and jsonb_typeof(new.data->'appointments') = 'array' then
    new.data := jsonb_set(new.data, '{appointments}', (
      select coalesce(jsonb_agg(
        case when completed ? (item->>'id') then
          item || jsonb_build_object(
            'status', 'ทำแล้ว',
            'completionNote', coalesce(completed->(item->>'id')->'completionNote', '""'::jsonb)
          )
        else item end order by position
      ), '[]'::jsonb)
      from jsonb_array_elements(new.data->'appointments') with ordinality as entries(item, position)
    ));
  end if;
  return new;
end;
$$;

drop trigger if exists preserve_completed_appointments on public.app_state;
create trigger preserve_completed_appointments
before update of data on public.app_state
for each row when (old.id = 'patriciaclinic-main')
execute function public.preserve_completed_appointments();

create or replace function public.complete_appointment(appointment_id text, note text)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  appointment jsonb;
  appointment_position bigint;
begin
  perform 1 from public.app_state where id = 'patriciaclinic-main' for update;

  select item, position - 1
  into appointment, appointment_position
  from public.app_state as clinic
  cross join lateral jsonb_array_elements(clinic.data->'appointments')
    with ordinality as entries(item, position)
  where clinic.id = 'patriciaclinic-main' and item->>'id' = appointment_id
  limit 1;

  if appointment is null or appointment->>'status' = 'ยกเลิก' then
    raise exception 'Appointment unavailable';
  end if;
  if appointment->>'status' = 'ทำแล้ว' then
    return appointment;
  end if;

  appointment := appointment || jsonb_build_object('status', 'ทำแล้ว', 'completionNote', coalesce(note, ''));
  update public.app_state
  set data = jsonb_set(data, array['appointments', appointment_position::text], appointment),
      updated_at = greatest(updated_at, clock_timestamp())
  where id = 'patriciaclinic-main';
  return appointment;
end;
$$;

revoke execute on function public.complete_appointment(text, text) from public;
grant execute on function public.complete_appointment(text, text) to anon;

commit;
