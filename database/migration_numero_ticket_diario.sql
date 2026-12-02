-- ============================================================
-- Migración: Numeración de tickets secuencial por sucursal,
-- reinicia cada día a medianoche (hora de Bolivia).
-- Ejecuta esto en el SQL Editor de Supabase.
-- Se puede ejecutar más de una vez sin problema.
-- ============================================================

-- 1. Tabla de contadores: un contador por (sucursal, día)
CREATE TABLE IF NOT EXISTS contador_tickets (
  sucursal_id   uuid NOT NULL REFERENCES sucursales(id),
  fecha         date NOT NULL,
  ultimo_numero integer NOT NULL DEFAULT 0,
  PRIMARY KEY (sucursal_id, fecha)
);

-- RLS sin políticas: nadie la lee ni la modifica desde la app o la API
-- pública; solo el trigger de abajo (SECURITY DEFINER) la usa.
ALTER TABLE contador_tickets ENABLE ROW LEVEL SECURITY;

-- 2. Función que asigna el siguiente número del día para la sucursal
--    de la venta que se está insertando (UPSERT atómico, seguro con
--    varios cajeros vendiendo a la vez).
--    El día se calcula en hora de Bolivia: Supabase trabaja en UTC y con
--    CURRENT_DATE el contador se reiniciaría a las 20:00, no a medianoche.
CREATE OR REPLACE FUNCTION asignar_numero_ticket_diario()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_numero integer;
BEGIN
  INSERT INTO contador_tickets (sucursal_id, fecha, ultimo_numero)
  VALUES (NEW.sucursal_id, (now() AT TIME ZONE 'America/La_Paz')::date, 1)
  ON CONFLICT (sucursal_id, fecha)
  DO UPDATE SET ultimo_numero = contador_tickets.ultimo_numero + 1
  RETURNING ultimo_numero INTO v_numero;

  NEW.numero_ticket := v_numero;
  RETURN NEW;
END;
$$;

-- 3. Trigger: corre antes de insertar cada venta
DROP TRIGGER IF EXISTS trg_numero_ticket_diario ON ventas;
CREATE TRIGGER trg_numero_ticket_diario
BEFORE INSERT ON ventas
FOR EACH ROW
EXECUTE FUNCTION asignar_numero_ticket_diario();

-- 4. La columna ya no necesita el default de la secuencia global
--    (SERIAL), ahora el trigger la controla.
ALTER TABLE ventas ALTER COLUMN numero_ticket DROP DEFAULT;

-- 5. Comprobación: debe salir trigger_instalado = true y la fecha de hoy en Bolivia.
SELECT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'trg_numero_ticket_diario') AS trigger_instalado,
       (now() AT TIME ZONE 'America/La_Paz')::date AS hoy_en_bolivia;
