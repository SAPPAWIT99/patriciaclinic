begin;

create or replace function public.preserve_completed_appointments()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  protected jsonb;
begin
  select jsonb_object_agg(item->>'id', item)
  into protected
  from jsonb_array_elements(old.data->'appointments') as entries(item)
  where item->>'id' is not null
    and (item->>'status' = 'ทำแล้ว' or item ? 'completionRevision');

  if protected is not null and jsonb_typeof(new.data->'appointments') = 'array' then
    new.data := jsonb_set(new.data, '{appointments}', (
      select coalesce(jsonb_agg(
        case when saved is not null and (
          coalesce((item->>'completionRevision')::bigint, 0) < coalesce((saved->>'completionRevision')::bigint, 0)
          or (saved->>'status' = 'ทำแล้ว'
              and coalesce((item->>'completionRevision')::bigint, 0) = coalesce((saved->>'completionRevision')::bigint, 0))
        ) then
          item || jsonb_build_object(
            'status', saved->'status',
            'completionNote', coalesce(saved->'completionNote', '""'::jsonb),
            'completionPreviousStatus', saved->'completionPreviousStatus',
            'completionRevision', coalesce(saved->'completionRevision', '0'::jsonb)
          )
        else item end order by position
      ), '[]'::jsonb)
      from jsonb_array_elements(new.data->'appointments') with ordinality as entries(item, position)
      cross join lateral (select protected->(item->>'id') as saved) as prior
    ));
  end if;
  return new;
end;
$$;

create or replace function public.set_appointment_completion(
  appointment_id text, completed boolean, note text, expected_revision bigint
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  appointment jsonb;
  appointment_position bigint;
  revision bigint;
  previous_status text;
begin
  perform 1 from public.app_state where id = 'patriciaclinic-main' for update;

  select item, position - 1 into appointment, appointment_position
  from public.app_state as clinic
  cross join lateral jsonb_array_elements(clinic.data->'appointments')
    with ordinality as entries(item, position)
  where clinic.id = 'patriciaclinic-main' and item->>'id' = appointment_id
  limit 1;

  if appointment is null or appointment->>'status' = 'ยกเลิก' then
    raise exception 'Appointment unavailable';
  end if;
  revision := coalesce((appointment->>'completionRevision')::bigint, 0);
  if expected_revision is not null and revision <> expected_revision then
    if revision = expected_revision + 1
       and coalesce(appointment->>'status' = 'ทำแล้ว', false) = completed then
      return appointment;
    end if;
    raise exception 'Appointment status changed';
  end if;
  if coalesce(appointment->>'status' = 'ทำแล้ว', false) = completed then
    return appointment;
  end if;

  if completed then
    appointment := appointment || jsonb_build_object(
      'status', 'ทำแล้ว',
      'completionNote', coalesce(note, ''),
      'completionPreviousStatus', appointment->>'status'
    );
  else
    previous_status := appointment->>'completionPreviousStatus';
    if previous_status is null or btrim(previous_status) = '' or previous_status in ('ทำแล้ว', 'ยกเลิก') then
      previous_status := 'ยืนยันแล้ว';
    end if;
    appointment := (appointment - 'completionPreviousStatus')
      || jsonb_build_object('status', previous_status, 'completionNote', '');
  end if;
  appointment := appointment || jsonb_build_object('completionRevision', revision + 1);
  update public.app_state
  set data = jsonb_set(data, array['appointments', appointment_position::text], appointment),
      updated_at = greatest(updated_at, clock_timestamp())
  where id = 'patriciaclinic-main';
  return appointment;
end;
$$;

-- Keep the previous client endpoint available during rollout.
create or replace function public.complete_appointment(appointment_id text, note text)
returns jsonb
language sql
set search_path = ''
as $$
  select public.set_appointment_completion(appointment_id, true, note, null);
$$;

revoke execute on function public.set_appointment_completion(text, boolean, text, bigint) from public;
grant execute on function public.set_appointment_completion(text, boolean, text, bigint) to anon;

commit;
