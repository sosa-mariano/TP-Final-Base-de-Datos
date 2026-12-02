-- =============================================================================
-- 02_triggers.sql
-- Sistema de Justicia - TP Final de Base de Datos (UADER, 2026)
--
-- Triggers del sistema (se ejecuta despues de 01_crear_db.sql y antes de la
-- carga de datos, para que la carga pase por los mismos controles que el uso
-- diario).
-- =============================================================================


-- =============================================================================
-- 1. trg_validar_transicion_estado
-- =============================================================================

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_transicion_estado()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_previo T_EstadoAcusado;
    v_fecha_previa  DATE;
BEGIN
    -- UPDATE y DELETE: el historial es inmodificable
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        RAISE EXCEPTION
            'El historial de estados es inmodificable: no se permite % sobre historialEstadoAcusado',
            TG_OP;
    END IF;

    -- INSERT: el estado vigente es el ultimo registro del acusado en la tabla
    SELECT h.estado, h.fecha_cambio
      INTO v_estado_previo, v_fecha_previa
      FROM historialEstadoAcusado h
     WHERE h.id_acusado = NEW.id_acusado
     ORDER BY h.fecha_cambio DESC, h.id_estado_acusado DESC
     LIMIT 1;

    -- Primer registro: debe ser Indagado
    IF NOT FOUND THEN
        IF NEW.estado <> 'Indagado' THEN
            RAISE EXCEPTION
                'El estado inicial del acusado % debe ser Indagado (se intento registrar %)',
                NEW.id_acusado, NEW.estado;
        END IF;
        RETURN NEW;
    END IF;

    -- Transiciones permitidas segun el estado vigente
    CASE v_estado_previo

        WHEN 'Indagado' THEN
            CASE NEW.estado
                WHEN 'Procesado' THEN
                    NULL;  -- transicion valida
                WHEN 'Indagado' THEN
                    RAISE EXCEPTION
                        'El estado no puede retroceder ni repetirse (acusado %: % -> %)',
                        NEW.id_acusado, v_estado_previo, NEW.estado;
                ELSE  -- Condenado / Sobreseido
                    RAISE EXCEPTION
                        'Transicion no permitida (acusado %: % -> %)',
                        NEW.id_acusado, v_estado_previo, NEW.estado;
            END CASE;

        WHEN 'Procesado' THEN
            CASE NEW.estado
                WHEN 'Condenado', 'Sobreseido' THEN
                    NULL;  -- transicion valida
                ELSE  -- Indagado / Procesado
                    RAISE EXCEPTION
                        'El estado no puede retroceder ni repetirse (acusado %: % -> %)',
                        NEW.id_acusado, v_estado_previo, NEW.estado;
            END CASE;

        WHEN 'Condenado', 'Sobreseido' THEN
            RAISE EXCEPTION
                'El acusado % ya esta resuelto (%): no se puede registrar el estado %',
                NEW.id_acusado, v_estado_previo, NEW.estado;

    END CASE;

    -- Transicion valida: queda controlar la cronologia
    IF NEW.fecha_cambio < v_fecha_previa THEN
        RAISE EXCEPTION
            'Fecha inconsistente: fecha_cambio (%) es anterior a la del registro previo (%) del acusado %',
            NEW.fecha_cambio, v_fecha_previa, NEW.id_acusado;
    END IF;

    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_transicion_estado
    BEFORE INSERT OR UPDATE OR DELETE ON historialEstadoAcusado
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_transicion_estado();

-- =============================================================================
-- 2. trg_cerrar_resolucion
-- =============================================================================
--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_cerrar_resolucion()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_numero_registro INTEGER;
BEGIN
 	-- Indagado / Procesado: no son estados de resolucion, no se toca nada
    IF NEW.estado NOT IN ('Condenado', 'Sobreseido') THEN
        RETURN NULL;
    END IF;

    -- 1) Resolucion del acusado: queda con la fecha del estado final.
    --    Primero buscamos a que causa pertenece el acusado.
    SELECT numero_registro
      INTO v_numero_registro
      FROM acusado
     WHERE id_acusado = NEW.id_acusado;

    UPDATE acusado
       SET fecha_resolucion = NEW.fecha_cambio
     WHERE id_acusado = NEW.id_acusado;

    -- 2) Resolucion de la causa: solo si no quedan acusados sin resolver
    --    (contamos los acusados de la causa que todavia no tienen fecha)
    IF (SELECT COUNT(*)
          FROM acusado
         WHERE numero_registro = v_numero_registro
           AND fecha_resolucion IS NULL) = 0 THEN

        -- La causa se cierra con la fecha mas reciente de sus acusados
        UPDATE causaJudicial
           SET fecha_resolucion = (SELECT MAX(fecha_resolucion)
                                     FROM acusado
                                    WHERE numero_registro = v_numero_registro)
         WHERE numero_registro = v_numero_registro
           AND fecha_resolucion IS NULL;   -- no sobrescribe una resolucion previa
    END IF;

    -- En un trigger AFTER el valor retornado se ignora
    RETURN NULL;

END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_cerrar_resolucion
    AFTER INSERT ON historialEstadoAcusado
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_cerrar_resolucion();

-- =============================================================================
-- 6. trg_validar_duenio_domicilio
-- =============================================================================

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_duenio_domicilio()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- 1) DELETE: no se pueden borrar duenios anteriores ni actuales
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'No se pueden borrar duenios anteriores (registro % del domicilio %)',
            OLD.id_duenio_domicilio, OLD.id_domicilio;
    END IF;

    -- 2) UPDATE: no se puede reasignar el periodo ni reabrir uno ya cerrado
    IF TG_OP = 'UPDATE' THEN
        IF NEW.id_duenio_domicilio IS DISTINCT FROM OLD.id_duenio_domicilio
           OR NEW.dni              IS DISTINCT FROM OLD.dni
           OR NEW.id_domicilio     IS DISTINCT FROM OLD.id_domicilio
           OR NEW.fecha_inicio     IS DISTINCT FROM OLD.fecha_inicio THEN
            RAISE EXCEPTION
                'No se puede reasignar el periodo de titularidad %',
                OLD.id_duenio_domicilio;
        END IF;

        IF OLD.fecha_fin IS NOT NULL AND NEW.fecha_fin IS NULL THEN
            RAISE EXCEPTION
                'El periodo de titularidad % ya esta cerrado y no puede reabrirse',
                OLD.id_duenio_domicilio;
        END IF;
    END IF;

    -- 3) Periodo invalido: lo rechaza ck_duenio_periodo (BEFORE corre antes que CHECK)
    IF NEW.fecha_fin IS NOT NULL AND NEW.fecha_fin < NEW.fecha_inicio THEN
        RETURN NEW;
    END IF;

    -- 4) Un solo duenio actual (fecha_fin nula) por domicilio
    IF NEW.fecha_fin IS NULL THEN
        IF EXISTS (
            SELECT 1
              FROM duenioDomicilio d
             WHERE d.id_domicilio = NEW.id_domicilio
               AND d.fecha_fin IS NULL
               AND (TG_OP = 'INSERT' OR d.id_duenio_domicilio <> NEW.id_duenio_domicilio)
        ) THEN
            RAISE EXCEPTION
                'El domicilio % ya tiene un duenio actual',
                NEW.id_domicilio;
        END IF;
    END IF;

    -- 5) Sin superposicion con otros periodos del mismo domicilio
    IF EXISTS (
        SELECT 1
          FROM duenioDomicilio d
         WHERE d.id_domicilio = NEW.id_domicilio
           AND (TG_OP = 'INSERT' OR d.id_duenio_domicilio <> NEW.id_duenio_domicilio)
           AND (NEW.fecha_fin IS NULL OR d.fecha_inicio <= NEW.fecha_fin)
           AND (d.fecha_fin   IS NULL OR NEW.fecha_inicio <= d.fecha_fin)
    ) THEN
        RAISE EXCEPTION
            'El domicilio % ya tiene un duenio en ese periodo (% .. %)',
            NEW.id_domicilio, NEW.fecha_inicio, COALESCE(NEW.fecha_fin::text, 'actual');
    END IF;

    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_duenio_domicilio
    BEFORE INSERT OR UPDATE OR DELETE ON duenioDomicilio
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_duenio_domicilio();

-- =============================================================================
-- 7. trg_validar_familiar
-- =============================================================================
--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_familiar()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_nac_persona  DATE;
    v_nac_familiar DATE;
BEGIN
	-- Autorrelacion: la rechaza ck_familiar_distintos (el BEFORE corre primero)
	IF NEW.dni_persona = NEW.dni_familiar THEN
	RETURN NEW;
	END IF;
	
    -- 1) Parentesco: no puede contradecir el vinculo inverso ya registrado
    IF EXISTS (
        SELECT 1
          FROM familiar f
         WHERE f.dni_persona  = NEW.dni_familiar
           AND f.dni_familiar = NEW.dni_persona
           AND NOT (   (NEW.parentesco IN ('Madre', 'Padre')     AND f.parentesco IN ('Hijo', 'Hija'))
                    OR (NEW.parentesco IN ('Hijo', 'Hija')       AND f.parentesco IN ('Madre', 'Padre'))
                    OR (NEW.parentesco IN ('Hermano', 'Hermana') AND f.parentesco IN ('Hermano', 'Hermana')))
    ) THEN
        RAISE EXCEPTION
            'Parentesco contradictorio: ya existe el vinculo entre estas dos personas y no coincide con el parentesco que se intenta registrar';
    END IF;

    -- 2) Edad: padre/madre al menos 12 anios mayor que el hijo
    SELECT p.fecha_nacimiento, f.fecha_nacimiento
      INTO v_nac_persona, v_nac_familiar
      FROM persona p, persona f
     WHERE p.dni = NEW.dni_persona
       AND f.dni = NEW.dni_familiar;

    IF (NEW.parentesco IN ('Madre', 'Padre') AND v_nac_familiar > v_nac_persona - INTERVAL '12 years')
    OR (NEW.parentesco IN ('Hijo', 'Hija')   AND v_nac_familiar < v_nac_persona + INTERVAL '12 years') THEN
        RAISE EXCEPTION
             'La fecha de nacimiento no es coherente: el padre o la madre debe haber nacido al menos 12 anios antes que su hijo o hija';
    END IF;

    -- 3) Todo en orden
    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_familiar
    BEFORE INSERT OR UPDATE ON familiar
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_familiar();