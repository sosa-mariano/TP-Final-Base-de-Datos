-- =============================================================================
-- fn_condenados_con_modificaciones 
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_condenados_con_modificaciones(p_id_secretaria INTEGER)
RETURNS TABLE (
    dni                  INTEGER,
    apellidos            VARCHAR,
    nombres              VARCHAR,
    edad                 INTEGER,
    numero_registro      INTEGER,
    id_condena           INTEGER,
    cant_extensiones     INTEGER,
    cant_reducciones     INTEGER,
    total_modificaciones INTEGER
)
AS $$
BEGIN
    IF p_id_secretaria IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la secretaria (parametro vacio).';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM secretaria s WHERE s.id_secretaria = p_id_secretaria) THEN
        RAISE EXCEPTION 'La secretaria % no existe.', p_id_secretaria;
    END IF;

    RETURN QUERY
    SELECT
        v.dni,
        v.apellidos,
        v.nombres,
        fn_calcular_edad(p.fecha_nacimiento)::INTEGER,
        v.numero_registro,
        v.id_condena,
        v.cantidad_extensiones::INTEGER,
        v.cantidad_reducciones::INTEGER,
        (v.cantidad_extensiones + v.cantidad_reducciones)::INTEGER
    FROM v_condena_vigente AS v
    JOIN persona AS p ON p.dni = v.dni
    WHERE v.id_secretaria = p_id_secretaria
      AND (v.cantidad_extensiones + v.cantidad_reducciones) >= 5
    ORDER BY (v.cantidad_extensiones + v.cantidad_reducciones) DESC;
END;
$$
LANGUAGE plpgsql;

COMMENT ON FUNCTION fn_condenados_con_modificaciones(INTEGER) IS
'Condenas de una secretaria con 5 o mas extensiones o reducciones (los traslados no suman).';



-- =============================================================================
--  fn_calcular_edad
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_calcular_edad(p_fecha_nacimiento DATE)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_hoy DATE := CURRENT_DATE;
    v_edad      INTEGER;
BEGIN
    IF p_fecha_nacimiento IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la fecha de nacimiento (parametro vacio).';
    END IF;

    IF p_fecha_nacimiento > v_fecha_hoy THEN
        RAISE EXCEPTION
            'La fecha de nacimiento (%) no puede ser posterior a la fecha actual (%).',
            p_fecha_nacimiento, v_fecha_hoy;
    END IF;

    v_edad := EXTRACT(YEAR FROM AGE(v_fecha_hoy, p_fecha_nacimiento))::INTEGER;

    RETURN v_edad;
END;
$$;

COMMENT ON FUNCTION fn_calcular_edad(DATE) IS
'Calcular la edad de una persona a partir de su fecha de nacimiento.';

-- =============================================================================
--  fn_causas_por_estado
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_causas_por_estado(
    p_id_secretaria INTEGER,
    p_meses         INTEGER DEFAULT 6
)
RETURNS TABLE (
    numero_registro INTEGER,
    caratula        VARCHAR,
    fecha_alta      DATE,
    dni             INTEGER,
    apellidos       VARCHAR,
    nombres         VARCHAR,
    estado_actual   T_EstadoAcusado
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_desde DATE;
BEGIN
    IF p_id_secretaria IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la secretaria (parametro vacio).';
    END IF;

    IF p_meses IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la cantidad de meses (parametro vacio).';
    END IF;

    IF p_meses <= 0 THEN
        RAISE EXCEPTION 'La cantidad de meses debe ser mayor a 0';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM secretaria s WHERE s.id_secretaria = p_id_secretaria) THEN
        RAISE EXCEPTION 'La secretaria solicitada no existe.';
    END IF;

    v_fecha_desde := (CURRENT_DATE - p_meses * INTERVAL '1 month')::date;

    RETURN QUERY
    SELECT
        c.numero_registro,
        c.caratula,
        c.fecha_alta,
        p.dni,
        p.apellidos,
        p.nombres,
        h.estado
    FROM causaJudicial AS c
    JOIN acusado AS a ON a.numero_registro = c.numero_registro
    JOIN persona AS p ON p.dni = a.dni
    -- Solo el ultimo registro del historial: es el estado actual del acusado
    JOIN historialEstadoAcusado AS h
        ON h.id_estado_acusado = (
            SELECT h2.id_estado_acusado
              FROM historialEstadoAcusado AS h2
             WHERE h2.id_acusado = a.id_acusado
             ORDER BY h2.fecha_cambio DESC, h2.id_estado_acusado DESC
             LIMIT 1
        )
    WHERE c.id_secretaria = p_id_secretaria
      AND c.fecha_alta BETWEEN v_fecha_desde AND CURRENT_DATE
    ORDER BY h.estado, c.fecha_alta;
END;
$$;

COMMENT ON FUNCTION fn_causas_por_estado(INTEGER, INTEGER) IS
'Causas de una secretaria dadas de alta en los ultimos N meses (6 por defecto), una fila por acusado con su estado actual.';

-- =============================================================================
--  sp_registrar_condena
-- =============================================================================

CREATE OR REPLACE PROCEDURE sp_registrar_condena(
    p_id_acusado     INTEGER,
    p_modalidad      T_Modalidad,
    p_duracion_meses INTEGER,
    p_fecha_inicio   DATE,
    p_id_unidad      INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_dni                   INTEGER;
    v_domicilio_principal   INTEGER;
    v_id_domicilio          INTEGER;
    v_fecha_fin             DATE;
    v_id_condena            INTEGER;
BEGIN
    -- 1) Parametros obligatorios (p_id_unidad es opcional: lo valida el CHECK)
    IF p_id_acusado IS NULL THEN
        RAISE EXCEPTION 'Debe indicar el acusado (parametro vacio).';
    END IF;

    IF p_modalidad IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la modalidad de la condena (parametro vacio).';
    END IF;

    IF p_duracion_meses IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la duracion de la condena en meses (parametro vacio).';
    END IF;

    IF p_fecha_inicio IS NULL THEN
        RAISE EXCEPTION 'Debe indicar la fecha de inicio de la condena (parametro vacio).';
    END IF;

    -- 2) El acusado debe existir (se busca de paso a que persona corresponde)
    SELECT a.dni
      INTO v_dni
      FROM acusado a
     WHERE a.id_acusado = p_id_acusado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El acusado % no existe.', p_id_acusado;
    END IF;

    -- 3) Si se informo una unidad, debe existir
    IF p_id_unidad IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM unidadCarcelaria u WHERE u.id_unidad = p_id_unidad) THEN
        RAISE EXCEPTION 'La unidad carcelaria % no existe.', p_id_unidad;
    END IF;

    -- 4) Fecha de fin: inicio mas duracion (misma formula que ck_condena_fecha_fin)
    v_fecha_fin := (p_fecha_inicio + p_duracion_meses * INTERVAL '1 month')::date;

    -- 5) Domiciliaria: el destino es el domicilio principal de la persona
    IF p_modalidad = 'Domiciliaria' THEN
        SELECT p.id_domicilio_principal
          INTO v_domicilio_principal
          FROM persona p
         WHERE p.dni = v_dni;

        IF v_domicilio_principal IS NULL THEN
            RAISE EXCEPTION
                'No se puede registrar una condena Domiciliaria: la persona (DNI %) no tiene domicilio principal.',
                v_dni;
        END IF;

        v_id_domicilio := v_domicilio_principal;
    END IF;
    -- Si la modalidad es Unidad, v_id_domicilio queda en NULL.

    -- 6) Nuevo id (la tabla no usa secuencias) e insercion de la condena.
    SELECT COALESCE(MAX(c.id_condena), 0) + 1
      INTO v_id_condena
      FROM condena c;

    INSERT INTO condena
        (id_condena, modalidad, duracion_meses, fecha_inicio, fecha_fin,
         id_acusado, id_unidad, id_domicilio)
    VALUES
        (v_id_condena, p_modalidad, p_duracion_meses, p_fecha_inicio, v_fecha_fin,
         p_id_acusado, p_id_unidad, v_id_domicilio);

    RAISE NOTICE 'Condena % registrada para el acusado % (% meses, inicio condena % -> fin condena %).',
        v_id_condena, p_id_acusado, p_duracion_meses, p_fecha_inicio, v_fecha_fin;
END;
$$;

COMMENT ON PROCEDURE sp_registrar_condena(INTEGER, T_Modalidad, INTEGER, DATE, INTEGER) IS
'Registra una condena: calcula fecha_fin (inicio + duracion) y, si es Domiciliaria, toma el domicilio principal de la persona (falla si no tiene). Las demas validaciones
las hacen los CHECK de condena y trg_validar_alta_condena.';

