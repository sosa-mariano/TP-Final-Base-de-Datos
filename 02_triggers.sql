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
-- 3. trg_validar_alta_condena
-- =============================================================================

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_alta_condena()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_actual       T_EstadoAcusado;
    v_fecha_condena       DATE;
    v_domicilio_principal INTEGER;
BEGIN
    -- 1) Estado vigente del acusado: ultimo registro de su historial
    SELECT h.estado, h.fecha_cambio
      INTO v_estado_actual, v_fecha_condena
      FROM historialEstadoAcusado h
     WHERE h.id_acusado = NEW.id_acusado
     ORDER BY h.fecha_cambio DESC, h.id_estado_acusado DESC
     LIMIT 1;

    IF NOT FOUND OR v_estado_actual <> 'Condenado' THEN
        RAISE EXCEPTION
            'Excepción: el acusado no está en estado condenado, no se puede dar de alta la condena';
    END IF;

    -- 2) Fecha de inicio: no puede ser anterior a la fecha en que paso a Condenado
    IF NEW.fecha_inicio < v_fecha_condena THEN
        RAISE EXCEPTION
            'La condena no puede iniciar antes de ser dictada (fecha alta condena: %, fecha dictado condena: %)',
            NEW.fecha_inicio, v_fecha_condena;
    END IF;

    -- 3) Baja: una condena nace activa (fecha_baja y motivo_baja deben ser nulos)
    IF NEW.fecha_baja IS NOT NULL OR NEW.motivo_baja IS NOT NULL THEN
        RAISE EXCEPTION
            'Una condena nueva no puede tener baja (fecha_baja y motivo_baja deben ser nulos)';
    END IF;

    -- 4) Modalidad domiciliaria: el domicilio debe ser el principal de la persona.
    --    Si id_domicilio viene nulo, no se valida aqui para que lo rechace ck_condena_destino.
    IF NEW.modalidad = 'Domiciliaria' AND NEW.id_domicilio IS NOT NULL THEN
        SELECT p.id_domicilio_principal
          INTO v_domicilio_principal
          FROM acusado a
          JOIN persona p ON p.dni = a.dni
         WHERE a.id_acusado = NEW.id_acusado;

        IF v_domicilio_principal IS NULL OR NEW.id_domicilio <> v_domicilio_principal THEN
            RAISE EXCEPTION
                'Una condena con modalidad Domiciliaria, debe establecer el como domicilio el domicilio principal del acusado';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_alta_condena
    BEFORE INSERT ON condena
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_alta_condena();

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
    
-- =============================================================================
-- 5. trg_proteger_condena
-- =============================================================================
-- Creacion de la funcion que dispara el trigger.

CREATE OR REPLACE FUNCTION fn_trg_proteger_condena()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ultima_modif date;
BEGIN
    -- DELETE: no se permite eliminar condenas
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'No se permite eliminar la condena %: debe registrarse su baja',
            OLD.id_condena;
    END IF;

    -- UPDATE: solo se admite registrar la baja (fecha_baja y motivo_baja)
    -- y conservar la fecha_fin original (y demas datos de la condena)
    IF TG_OP = 'UPDATE' THEN
        IF NEW.id_condena IS DISTINCT FROM OLD.id_condena
           OR NEW.modalidad IS DISTINCT FROM OLD.modalidad
           OR NEW.duracion_meses IS DISTINCT FROM OLD.duracion_meses
           OR NEW.fecha_inicio IS DISTINCT FROM OLD.fecha_inicio
           OR NEW.fecha_fin IS DISTINCT FROM OLD.fecha_fin
           OR NEW.id_acusado IS DISTINCT FROM OLD.id_acusado
           OR NEW.id_unidad IS DISTINCT FROM OLD.id_unidad
           OR NEW.id_domicilio IS DISTINCT FROM OLD.id_domicilio THEN
            RAISE EXCEPTION
                'La condena % solo admite su baja (fecha_baja y motivo_baja), el resto de los campos solo se pueden modificar en la tabla modificacionCondena',
                OLD.id_condena;
        END IF;

        -- Si ya tenia baja registrada, no se permite modificarla ni quitarla
		IF OLD.fecha_baja IS NOT NULL OR OLD.motivo_baja IS NOT NULL THEN
			RAISE EXCEPTION
			'La condena % ya fue dada de baja: no se puede reactivar ni modificar',
			OLD.id_condena;
		END IF

        IF NEW.motivo_baja IS NOT NULL AND btrim(NEW.motivo_baja) = '' THEN
            RAISE EXCEPTION
                'El motivo_baja de la condena % no puede estar vacio',
                OLD.id_condena;
        END IF;

	  -- fecha_baja no anterior a la ultima modificacion registrada
		IF NEW.fecha_baja IS NOT NULL THEN
			SELECT MAX(fecha_modificacion)
			  INTO v_ultima_modif
			  FROM modificacionCondena
			 WHERE id_condena = OLD.id_condena;

		 IF v_ultima_modif IS NOT NULL AND NEW.fecha_baja < v_ultima_modif THEN
            RAISE EXCEPTION
                'Fecha de baja invalida (%): es anterior a la ultima modificacion (%) de la condena %',
                NEW.fecha_baja, v_ultima_modif, OLD.id_condena;
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

-- Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_proteger_condena
    BEFORE UPDATE OR DELETE ON condena
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_proteger_condena();

-- =============================================================================
-- 6. trg_validar_duenio_domicilio
-- =============================================================================
-- Creacion de la funcion que dispara el trigger.

CREATE OR REPLACE FUNCTION fn_trg_validar_duenio_domicilio()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- DELETE: no se permite borrar periodos de titularidad
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'No se permite eliminar el registro de titularidad % del domicilio %',
            OLD.id_duenio_domicilio, OLD.id_domicilio;
    END IF;

    -- UPDATE: no se permite reasignar periodos (ni cambiar id_duenio_domicilio,
    -- dni, id_domicilio ni fecha_inicio); solo se admite cerrar o ajustar fecha_fin
    IF TG_OP = 'UPDATE' THEN
		-- Un periodo ya cerrado no puede reabrirse
		IF OLD.fecha_fin IS NOT NULL AND NEW.fecha_fin IS NULL THEN
			RAISE EXCEPTION
			'El periodo de titularidad % ya esta cerrado y no puede reabrirse',
			OLD.id_duenio_domicilio;
		END IF;

        IF NEW.id_duenio_domicilio IS DISTINCT FROM OLD.id_duenio_domicilio
           OR NEW.dni IS DISTINCT FROM OLD.dni
           OR NEW.id_domicilio IS DISTINCT FROM OLD.id_domicilio
           OR NEW.fecha_inicio IS DISTINCT FROM OLD.fecha_inicio THEN
            RAISE EXCEPTION
                'No se permite reasignar ni modificar los datos base del periodo de titularidad %',
                OLD.id_duenio_domicilio;
        END IF;
    END IF;

	-- Periodo invalido: lo rechaza ck_duenio_periodo (los BEFORE corren antes que los CHECK)
	IF NEW.fecha_fin IS NOT NULL AND NEW.fecha_fin < NEW.fecha_inicio THEN
		RETURN NEW;
	END IF;

    -- INSERT o UPDATE: validar que no haya un segundo duenio actual (fecha_fin IS NULL)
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

	-- ni periodos superpuestos en el mismo domicilio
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

-- Declaracion del trigger sobre la tabla.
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


-- =============================================================================
-- 8. trg_validar_acusado
-- =============================================================================

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_validar_acusado()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_dni_juez       INTEGER;
    v_dni_secretario INTEGER;
    v_fecha_res      DATE;
BEGIN
    -- En UPDATE solo se revalida si cambia la persona o la causa
    -- (permite que trg_cerrar_resolucion complete fecha_resolucion sin bloqueos)
    IF TG_OP = 'UPDATE'
       AND NEW.dni IS NOT DISTINCT FROM OLD.dni
       AND NEW.numero_registro IS NOT DISTINCT FROM OLD.numero_registro THEN
        RETURN NEW;
    END IF;

    SELECT c.dni_juez, c.dni_secretario, c.fecha_resolucion
      INTO v_dni_juez, v_dni_secretario, v_fecha_res
      FROM causaJudicial c
     WHERE c.numero_registro = NEW.numero_registro;

    -- 1) El juez de la causa no puede ser acusado en ella
    IF NEW.dni = v_dni_juez THEN
        RAISE EXCEPTION
            'El juez (DNI %) no puede ser acusado en su causa (%)',
            NEW.dni, NEW.numero_registro;
    END IF;

    -- 2) El secretario de la causa no puede ser acusado en ella
    IF NEW.dni = v_dni_secretario THEN
        RAISE EXCEPTION
            'El secretario (DNI %) no puede ser acusado en su causa (%)',
            NEW.dni, NEW.numero_registro;
    END IF;

    -- 3) No se pueden agregar acusados a una causa ya resuelta
    IF v_fecha_res IS NOT NULL THEN
        RAISE EXCEPTION
            'No se pueden agregar acusados a una causa resuelta (causa %, resuelta el %)',
            NEW.numero_registro, v_fecha_res;
    END IF;

    -- 4) Todo en orden
    RETURN NEW;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_acusado
    BEFORE INSERT OR UPDATE ON acusado
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_validar_acusado();

-- El documento Triggers Documento.v2 define este trigger como "BEFORE INSERT OR UPDATE
-- y AFTER INSERT". PostgreSQL admite un solo momento de disparo por trigger (BEFORE o
-- AFTER, nunca los dos), por lo que se implementa en dos: el BEFORE de arriba valida y
-- este AFTER INSERT registra el estado inicial (requiere que la fila de acusado ya
-- exista, por la clave foranea de historialEstadoAcusado).

--Creacion de la funcion que dispara el trigger.
CREATE OR REPLACE FUNCTION fn_trg_acusado_estado_inicial()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_alta DATE;
    v_id_estado  INTEGER;
BEGIN
    -- Solo se registra el estado inicial si el acusado todavia no tiene historial
    IF NOT EXISTS (SELECT 1
                     FROM historialEstadoAcusado h
                    WHERE h.id_acusado = NEW.id_acusado) THEN

        -- El estado inicial lleva la fecha de alta de la causa
        SELECT c.fecha_alta
          INTO v_fecha_alta
          FROM causaJudicial c
         WHERE c.numero_registro = NEW.numero_registro;

        SELECT COALESCE(MAX(id_estado_acusado), 0) + 1
          INTO v_id_estado
          FROM historialEstadoAcusado;

        INSERT INTO historialEstadoAcusado (id_estado_acusado, estado, fecha_cambio, id_acusado)
        VALUES (v_id_estado, 'Indagado', v_fecha_alta, NEW.id_acusado);
    END IF;

    -- En un trigger AFTER el valor retornado se ignora
    RETURN NULL;
END;
$$;

--Declaracion del trigger sobre la tabla.
CREATE TRIGGER trg_validar_acusado_alta
    AFTER INSERT ON acusado
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_acusado_estado_inicial();
