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
-- 4. trg_validar_modificacion_condena
-- =============================================================================

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_modificacion_condena()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    -- Datos originales de la condena
    v_fecha_inicio_condena      DATE;
    v_fecha_baja_condena        DATE;
    v_duracion_original         SMALLINT;
    v_unidad_original           INTEGER;
    v_domicilio_original        INTEGER;
    v_id_acusado                INTEGER;

    -- Historial de modificaciones de la condena
    v_fecha_ultima_modificacion DATE;

    -- Valores vigentes (los de la ultima modificacion que corresponda, o los originales)
    v_duracion_vigente          SMALLINT;
    v_unidad_vigente            INTEGER;
    v_domicilio_vigente         INTEGER;

    -- Domicilio principal de la persona condenada
    v_domicilio_principal       INTEGER;
BEGIN
    -- 1) UPDATE y DELETE: las modificaciones son inmodificables
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        RAISE EXCEPTION
            'Las modificaciones son inmodificables: no se permite % sobre modificacionCondena',
            TG_OP;
    END IF;

    -- 2) Datos originales de la condena (si no existe, se devuelve NEW y la rechaza la FK)
    SELECT c.fecha_inicio, c.fecha_baja, c.duracion_meses,
           c.id_unidad, c.id_domicilio, c.id_acusado
      INTO v_fecha_inicio_condena, v_fecha_baja_condena, v_duracion_original,
           v_unidad_original, v_domicilio_original, v_id_acusado
      FROM condena c
     WHERE c.id_condena = NEW.id_condena;

    IF NOT FOUND THEN
        RETURN NEW;
    END IF;

    -- 3) Condiciones comunes: condena activa (fecha_baja nula) y fecha coherente
    IF v_fecha_baja_condena IS NOT NULL THEN
        RAISE EXCEPTION
            'La condena % no esta activa (dada de baja el %)',
            NEW.id_condena, v_fecha_baja_condena;
    END IF;

    IF NEW.fecha < v_fecha_inicio_condena THEN
        RAISE EXCEPTION
            'Fecha inconsistente: la fecha (%) es anterior al inicio de la condena (%)',
            NEW.fecha, v_fecha_inicio_condena;
    END IF;

    SELECT MAX(m.fecha)
      INTO v_fecha_ultima_modificacion
      FROM modificacionCondena m
     WHERE m.id_condena = NEW.id_condena;

    IF v_fecha_ultima_modificacion IS NOT NULL AND NEW.fecha < v_fecha_ultima_modificacion THEN
        RAISE EXCEPTION
            'Fecha inconsistente: la fecha (%) es anterior a la ultima modificacion (%) de la condena %',
            NEW.fecha, v_fecha_ultima_modificacion, NEW.id_condena;
    END IF;

    -- 4) Duracion vigente: la de la ultima Extension o Reduccion, o la original si no hay
    SELECT m.duracion_nueva_meses
      INTO v_duracion_vigente
      FROM modificacionCondena m
     WHERE m.id_condena = NEW.id_condena
       AND m.tipo IN ('Extension', 'Reduccion')
     ORDER BY m.fecha DESC, m.id_modificacion DESC
     LIMIT 1;

    IF NOT FOUND THEN
        v_duracion_vigente := v_duracion_original;
    END IF;

    -- 5) Validaciones especificas segun tipo
    --    (la condicion "duracion_nueva_meses > 0" deja que ck_modif_duracion rechace
    --    las duraciones no positivas, para que este trigger no pise ese error)
    CASE NEW.tipo

        WHEN 'Extension' THEN
            IF NEW.duracion_nueva_meses > 0
               AND NEW.duracion_nueva_meses <= v_duracion_vigente THEN
                RAISE EXCEPTION
                    'La extension debe ser mayor a la duracion vigente (condena %: vigente %, informada %)',
                    NEW.id_condena, v_duracion_vigente, NEW.duracion_nueva_meses;
            END IF;

        WHEN 'Reduccion' THEN
            IF NEW.duracion_nueva_meses > 0
               AND NEW.duracion_nueva_meses >= v_duracion_vigente THEN
                RAISE EXCEPTION
                    'Reduccion invalida: debe ser menor a la duracion vigente (condena %: vigente %, informada %)',
                    NEW.id_condena, v_duracion_vigente, NEW.duracion_nueva_meses;
            END IF;

        WHEN 'Traslado' THEN
            IF NEW.duracion_nueva_meses > 0
               AND NEW.duracion_nueva_meses <> v_duracion_vigente THEN
                RAISE EXCEPTION
                    'El traslado no altera la duracion (condena %: vigente %, informada %)',
                    NEW.id_condena, v_duracion_vigente, NEW.duracion_nueva_meses;
            END IF;

            -- Solo valida el destino si vino exactamente uno informado; si vinieron
            -- ambos o ninguno, se deja pasar para que lo rechace ck_modif_destino
            IF (NEW.id_unidad IS NOT NULL) <> (NEW.id_domicilio IS NOT NULL) THEN

                -- Destino vigente: el del ultimo Traslado, o el original si no hay
                SELECT m.id_unidad, m.id_domicilio
                  INTO v_unidad_vigente, v_domicilio_vigente
                  FROM modificacionCondena m
                 WHERE m.id_condena = NEW.id_condena
                   AND m.tipo = 'Traslado'
                 ORDER BY m.fecha DESC, m.id_modificacion DESC
                 LIMIT 1;

                IF NOT FOUND THEN
                    v_unidad_vigente    := v_unidad_original;
                    v_domicilio_vigente := v_domicilio_original;
                END IF;

                -- Aca id_unidad es nulo (exactamente uno informado): es un traslado a
                -- domicilio, que debe ser el domicilio principal de la persona
                IF NEW.id_domicilio IS NOT NULL THEN
                    SELECT p.id_domicilio_principal
                      INTO v_domicilio_principal
                      FROM acusado a
                      JOIN persona p ON p.dni = a.dni
                     WHERE a.id_acusado = v_id_acusado;

                    IF v_domicilio_principal IS NULL
                       OR NEW.id_domicilio <> v_domicilio_principal THEN
                        RAISE EXCEPTION
                            'Debe ser el domicilio principal de la persona (se informo %, principal: %)',
                            NEW.id_domicilio, COALESCE(v_domicilio_principal::text, 'ninguno');
                    END IF;
                END IF;

                -- El destino nuevo debe ser distinto del vigente
                -- (IS NOT DISTINCT FROM trata dos NULL como iguales; con "=" daria NULL)
                IF (NEW.id_unidad, NEW.id_domicilio)
                       IS NOT DISTINCT FROM (v_unidad_vigente, v_domicilio_vigente) THEN
                    RAISE EXCEPTION
                        'El traslado debe cambiar el destino vigente de la condena %',
                        NEW.id_condena;
                END IF;
            END IF;

        ELSE
            -- tipo nulo: lo rechaza el NOT NULL de la tabla. Sin esta rama, el CASE
            -- fallaria con "case not found" antes de que el NOT NULL llegue a evaluarse.
            NULL;

    END CASE;

    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_modificacion_condena
    BEFORE INSERT OR UPDATE OR DELETE ON modificacionCondena
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_modificacion_condena();