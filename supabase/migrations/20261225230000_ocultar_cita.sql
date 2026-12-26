-- El cliente quita una cita de su historial sin borrarla: el negocio la conserva.
-- Errores propios: CP002 datos no válidos, CP003 sin sesión.

alter table public.citas
  add column if not exists oculta_cliente boolean not null default false;

create or replace function public.ocultar_cita(p_id_cita bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id_usuario bigint;
  v_fecha date;
  v_estado text;
begin
  select u.id_usuario into v_id_usuario
  from public.usuarios u
  where u.auth_id::text = auth.uid()::text;

  if v_id_usuario is null then
    raise exception 'Debes iniciar sesión para cambiar tu historial.' using errcode = 'CP003';
  end if;

  -- Bloquea la fila: el estado no puede cambiar entre la comprobación y el update.
  select c.fecha_cita::date, c.estado::text into v_fecha, v_estado
  from public.citas c
  where c.id_cita = p_id_cita
    and c."id_userCliente" = v_id_usuario
  for update;

  -- Mismo mensaje si no existe o es de otra persona.
  if not found then
    raise exception 'No encontramos esta cita en tu historial.' using errcode = 'CP002';
  end if;

  if v_estado not in ('completada', 'cancelada', 'rechazada')
     and v_fecha >= (now() at time zone 'America/Santo_Domingo')::date then
    raise exception 'Solo puedes quitar citas pasadas o finalizadas.' using errcode = 'CP002';
  end if;

  update public.citas set oculta_cliente = true where id_cita = p_id_cita;
end;
$$;

-- Solo usuarios con sesión iniciada.
revoke all on function public.ocultar_cita(bigint) from public, anon;
grant execute on function public.ocultar_cita(bigint) to authenticated;
