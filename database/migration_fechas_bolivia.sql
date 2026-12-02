-- ============================================================
-- Migración: fechas con el día de Bolivia (America/La_Paz).
-- CURRENT_DATE usa la zona de la sesión (UTC en Supabase), y el
-- frontend viejo mandaba la fecha UTC: desde las 20:00 de Bolivia
-- se guardaba la fecha de mañana.
-- Ejecuta esto en el SQL Editor de Supabase después de desplegar
-- el frontend nuevo. Se puede correr más de una vez sin problema.
-- ============================================================

-- 1. Defaults: el día de Bolivia en vez de CURRENT_DATE
--    (para inserts que no manden la fecha, p. ej. desde SQL).
ALTER TABLE compras
  ALTER COLUMN fecha_compra SET DEFAULT ((now() AT TIME ZONE 'America/La_Paz')::date);
ALTER TABLE bitacora_asistencia
  ALTER COLUMN fecha SET DEFAULT ((now() AT TIME ZONE 'America/La_Paz')::date);

-- 2. Compras registradas entre las 20:00 y las 23:59 quedaron con la
--    fecha UTC (el día siguiente). Solo se corrigen las que tienen
--    justo la fecha UTC de su registro y no coincide con la de Bolivia,
--    así que una fecha puesta a mano no se toca.
UPDATE compras
SET fecha_compra = (created_at AT TIME ZONE 'America/La_Paz')::date
WHERE fecha_compra = (created_at AT TIME ZONE 'UTC')::date
  AND fecha_compra <> (created_at AT TIME ZONE 'America/La_Paz')::date;

-- 3. Lo mismo para la asistencia, según la hora de entrada.
--    Por el UNIQUE (empleado_id, fecha), un registro no se mueve si el
--    empleado ya tiene otro ese día. Se repite hasta que no cambie nada:
--    con entradas nocturnas seguidas, cada una ocupa el día real de la
--    siguiente y se van liberando en cadena.
DO $$
BEGIN
  LOOP
    UPDATE bitacora_asistencia b
    SET fecha = (b.hora_entrada AT TIME ZONE 'America/La_Paz')::date
    WHERE b.fecha = (b.hora_entrada AT TIME ZONE 'UTC')::date
      AND b.fecha <> (b.hora_entrada AT TIME ZONE 'America/La_Paz')::date
      AND NOT EXISTS (
        SELECT 1 FROM bitacora_asistencia o
        WHERE o.empleado_id = b.empleado_id
          AND o.fecha = (b.hora_entrada AT TIME ZONE 'America/La_Paz')::date
      );
    EXIT WHEN NOT FOUND;
  END LOOP;
END $$;

-- 4. Revisión: asistencias que no se pudieron corregir porque ese día
--    el empleado ya tenía otro registro (marcó dos veces por el bug).
--    Sin filas = todo corregido. Con filas = revisarlas a mano y volver
--    a correr esta migración (al resolver una se pueden destrabar otras).
SELECT b.id, p.nombre, p.apellido,
       b.fecha AS fecha_guardada,
       (b.hora_entrada AT TIME ZONE 'America/La_Paz')::date AS fecha_real,
       b.hora_entrada AT TIME ZONE 'America/La_Paz' AS entrada_bolivia,
       b.hora_salida  AT TIME ZONE 'America/La_Paz' AS salida_bolivia
FROM bitacora_asistencia b
JOIN perfiles p ON p.id = b.empleado_id
WHERE b.fecha = (b.hora_entrada AT TIME ZONE 'UTC')::date
  AND b.fecha <> (b.hora_entrada AT TIME ZONE 'America/La_Paz')::date
ORDER BY b.fecha;
