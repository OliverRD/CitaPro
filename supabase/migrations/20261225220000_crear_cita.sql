-- Reserva de citas sin solapamientos y en una sola transacción.
-- Errores propios: CP001 horario ocupado, CP002 datos no válidos, CP003 sin sesión.

-- ¿Está libre el profesional durante [fecha + hora, + duración)?
create or replace function public.profesional_disponible(
  p_id_profesional bigint,
  p_fecha date,
  p_hora time,
  p_duracion integer
) returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1
    from public.citas c
    cross join lateral (
      select c.fecha_cita::date + c.hora::time as inicio,
             -- Misma regla que la app: 30 min si el servicio no tiene duración.
             coalesce(sum(coalesce(s.duracion, 30)), 30)::integer as minutos
      from public.detalle_cita d
      join public.servicios s on s.id_servicio = d.id_servicio
      where d.id_cita = c.id_cita
    ) x
    where c.id_profesional = p_id_profesional
      -- Días vecinos incluidos por las citas que cruzan la medianoche.
      and c.fecha_cita::date between p_fecha - 1 and p_fecha + 1
      and c.estado::text not in ('cancelada', 'rechazada')
      and x.inicio < p_fecha + p_hora + make_interval(mins => p_duracion)
      and x.inicio + make_interval(mins => x.minutos) > p_fecha + p_hora
  );
$$;

-- Crea la cita y su detalle. Cliente, precios y duración salen de la base de
-- datos, nunca de lo que envía la app.
create or replace function public.crear_cita(
  p_id_negocio bigint,
  p_id_profesional bigint,
  p_fecha date,
  p_hora time,
  p_servicios bigint[]
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_servicios bigint[];
  v_id_usuario bigint;
  v_id_cita bigint;
  v_encontrados integer;
  v_duracion integer;
  v_total numeric;
begin
  select u.id_usuario into v_id_usuario
  from public.usuarios u
  where u.auth_id::text = auth.uid()::text;

  if v_id_usuario is null then
    raise exception 'Debes iniciar sesión para reservar.' using errcode = 'CP003';
  end if;

  if p_fecha is null or p_hora is null then
    raise exception 'Selecciona la fecha y la hora.' using errcode = 'CP002';
  end if;

  if p_fecha + p_hora < now() at time zone 'America/Santo_Domingo' then
    raise exception 'No puedes reservar en una hora que ya pasó.' using errcode = 'CP002';
  end if;

  if not exists (
    select 1 from public.profesionales p
    where p.id_profesional = p_id_profesional and p.id_negocio = p_id_negocio
  ) then
    raise exception 'El profesional no pertenece a este negocio.' using errcode = 'CP002';
  end if;

  select array_agg(distinct t.id) into v_servicios
  from unnest(p_servicios) as t(id);

  select count(*), sum(coalesce(s.duracion, 30)), sum(s.precio)
    into v_encontrados, v_duracion, v_total
  from public.servicios s
  where s.id_servicio = any(v_servicios)
    and s.id_negocio = p_id_negocio
    and s.activo;

  if v_encontrados = 0 or v_encontrados <> cardinality(v_servicios) then
    raise exception 'Alguno de los servicios ya no está disponible.' using errcode = 'CP002';
  end if;

  -- Las reservas del mismo profesional pasan de una en una.
  perform pg_advisory_xact_lock(hashtextextended('cita_profesional:' || p_id_profesional, 0));

  if not public.profesional_disponible(p_id_profesional, p_fecha, p_hora, v_duracion) then
    raise exception 'El profesional ya no está disponible en ese horario.' using errcode = 'CP001';
  end if;

  insert into public.citas
    ("id_userCliente", id_negocio, id_profesional, fecha_cita, hora, total, estado)
  values
    (v_id_usuario, p_id_negocio, p_id_profesional, p_fecha, p_hora, v_total, 'pendiente')
  returning id_cita into v_id_cita;

  insert into public.detalle_cita (id_cita, id_servicio, cantidad, precio)
  select v_id_cita, s.id_servicio, 1, s.precio
  from public.servicios s
  where s.id_servicio = any(v_servicios);

  return jsonb_build_object('id_cita', v_id_cita, 'total', v_total);
end;
$$;

-- Solo usuarios con sesión iniciada.
revoke all on function public.profesional_disponible(bigint, date, time, integer) from public, anon;
revoke all on function public.crear_cita(bigint, bigint, date, time, bigint[]) from public, anon;
grant execute on function public.profesional_disponible(bigint, date, time, integer) to authenticated;
grant execute on function public.crear_cita(bigint, bigint, date, time, bigint[]) to authenticated;
