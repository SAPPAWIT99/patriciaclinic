begin;

create or replace function public.appointment_status_changes(known jsonb)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object('id', item->>'id', 'status', item->>'status',
      'completionRevision', coalesce(item->'completionRevision', '0'::jsonb))
    || case when item->>'status' = 'ทำแล้ว' or item ? 'completionRevision' then
      jsonb_build_object('completionNote', item->>'completionNote',
        'completionPreviousStatus', item->>'completionPreviousStatus')
      else '{}'::jsonb end
  ), '[]'::jsonb)
  from public.app_state as clinic
  cross join lateral jsonb_array_elements(clinic.data->'appointments') as entries(item)
  where clinic.id = 'patriciaclinic-main'
    and known ? (item->>'id')
    and known->(item->>'id') is distinct from jsonb_build_array(
      item->>'status', coalesce(item->'completionRevision', '0'::jsonb));
$$;

create or replace function public.confirm_appointment(appointment_id text, expected_revision bigint)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  appointment jsonb;
  appointment_position bigint;
  revision bigint;
begin
  perform 1 from public.app_state where id = 'patriciaclinic-main' for update;

  select item, position - 1 into appointment, appointment_position
  from public.app_state as clinic
  cross join lateral jsonb_array_elements(clinic.data->'appointments')
    with ordinality as entries(item, position)
  where clinic.id = 'patriciaclinic-main' and item->>'id' = appointment_id
  limit 1;

  if appointment is null then raise exception 'Appointment unavailable'; end if;
  revision := coalesce((appointment->>'completionRevision')::bigint, 0);
  if appointment->>'status' = 'ยืนยันแล้ว' then
    return jsonb_build_object('id', appointment_id, 'status', 'ยืนยันแล้ว', 'completionRevision', revision);
  end if;
  if revision is distinct from expected_revision
      or coalesce(btrim(appointment->>'status'), '') not in ('รอคอนเฟิร์มเวลา', 'รอยืนยัน') then
    raise exception 'Appointment status changed';
  end if;

  appointment := appointment || jsonb_build_object('status', 'ยืนยันแล้ว', 'completionRevision', revision + 1,
    'completionNote', '', 'completionPreviousStatus', null);
  update public.app_state
  set data = jsonb_set(data, array['appointments', appointment_position::text], appointment),
      updated_at = greatest(updated_at, clock_timestamp())
  where id = 'patriciaclinic-main';
  return jsonb_build_object('id', appointment_id, 'status', 'ยืนยันแล้ว', 'completionRevision', revision + 1);
end;
$$;

revoke execute on function public.appointment_status_changes(jsonb) from public;
revoke execute on function public.confirm_appointment(text, bigint) from public;
grant execute on function public.appointment_status_changes(jsonb) to anon;
grant execute on function public.confirm_appointment(text, bigint) to anon;

commit;
