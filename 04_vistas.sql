
-- =============================================================================
-- 04_vistas.sql
-- Sistema de Justicia - TP Final de Base de Datos (UADER, 2026)
-- =============================================================================


-- =============================================================================
-- Vista: v_condena_vigente
--
-- Objetivo:
-- Mostrar, para cada condena, sus datos vigentes teniendo en cuenta
-- las modificaciones que se hayan registrado.
--
-- La vista permite consultar:
--   - Duracion vigente.
--   - Modalidad vigente.
--   - Destino vigente (unidad carcelaria o domicilio).
--   - Fecha de fin vigente y fecha de fin original.
--   - Cantidad de extensiones, reducciones y traslados.
--   - Si la condena esta activa y si esta vencida.
-- =============================================================================

-- Creamos la vista. OR REPLACE permite volver a ejecutar este script
-- si la vista ya existe, reemplazando su definicion anterior.

CREATE OR REPLACE VIEW v_condena_vigente AS

SELECT
    -- -------------------------------------------------------------------------
    -- 1. DATOS GENERALES DE LA CONDENA
    -- -------------------------------------------------------------------------
    c.id_condena,
    c.id_acusado,
    -- Datos personales del acusado.
    a.dni,
    p.nombres,
    p.apellidos,
    -- Numero de registro de la causa y secretaria a la que pertenece.
    a.numero_registro,
    cj.id_secretaria,
    -- Fechas y datos originales de la condena.
    c.fecha_inicio,
    c.fecha_baja,
    c.motivo_baja,
  -- -------------------------------------------------------------------------
    -- 2. DURACION VIGENTE
    -- -------------------------------------------------------------------------
    -- Tomamos la duracion de la ultima Extension o Reduccion registrada (ultima_duracion, ver seccion 10).
    -- Si la condena no tuvo ninguna, conservamos la duracion original.
    COALESCE(ultima_duracion.duracion_nueva_meses, c.duracion_meses) AS duracion_vigente,
    -- -------------------------------------------------------------------------
    -- 3. MODALIDAD VIGENTE: Buscamos el ultimo traslado registrado para la condena.
    -- Si no hubo, conservamos la modalidad original.
    -- -------------------------------------------------------------------------
    CASE
        WHEN ultimo_traslado.id_modificacion IS NULL
            THEN c.modalidad
        WHEN ultimo_traslado.id_domicilio IS NOT NULL
            THEN 'Domiciliaria'::T_Modalidad
        ELSE 'Unidad'::T_Modalidad
    END AS modalidad_vigente,
    -- -------------------------------------------------------------------------
    -- 4. DESTINO VIGENTE: Si hubo un traslado, tomamos el destino del ultimo traslado.
    -- Si no hubo, conservamos el destino original de la condena.
    -- -------------------------------------------------------------------------
    CASE
        WHEN ultimo_traslado.id_modificacion IS NOT NULL
            THEN ultimo_traslado.id_unidad
        ELSE c.id_unidad
    END AS id_unidad_vigente,

    CASE
        WHEN ultimo_traslado.id_modificacion IS NOT NULL
            THEN ultimo_traslado.id_domicilio
        ELSE c.id_domicilio
    END AS id_domicilio_vigente,
    -- -------------------------------------------------------------------------
    -- 5. FECHA DE FIN VIGENTE
    -- -------------------------------------------------------------------------
    -- La fecha_fin de la tabla condena conserva el valor ORIGINAL y no cambia
    -- cuando hay extensiones o reducciones. Por eso la fecha de fin vigente se
    -- calcula de nuevo: fecha_inicio + duracion vigente.
    (
        c.fecha_inicio + COALESCE(ultima_duracion.duracion_nueva_meses, c.duracion_meses) * INTERVAL '1 month'
    )::date AS fecha_fin_vigente,
    -- -------------------------------------------------------------------------
    -- 6. CANTIDAD DE MODIFICACIONES: Obtenemos la cantidad de extensiones, reducciones y traslados por condena
    -- -------------------------------------------------------------------------
    -- COALESCE permite mostrar 0 cuando una condena no tiene modificaciones(NULL).
    COALESCE(resumen.cantidad_extensiones, 0) AS cantidad_extensiones,
    COALESCE(resumen.cantidad_reducciones, 0) AS cantidad_reducciones,
    COALESCE(resumen.cantidad_traslados, 0) AS cantidad_traslados,
    COALESCE(resumen.cantidad_traslados_unidad, 0) AS cantidad_traslados_unidad,
    -- -------------------------------------------------------------------------
    -- 7. COLUMNAS NUEVAS
    -- -------------------------------------------------------------------------
    -- Fecha de fin ORIGINAL de la condena (fecha_inicio + duracion original).
    c.fecha_fin AS fecha_fin_original,
    -- Condena ACTIVA: ya iniciada y sin baja.
    ( c.fecha_inicio <= CURRENT_DATE AND c.fecha_baja IS NULL ) AS esta_activa,
    -- Condena VENCIDA: su fecha de fin vigente es anterior a hoy, haya sido o
    -- no dada de baja. Se usa la fecha de fin VIGENTE y no la original.
    (
        (
            c.fecha_inicio + COALESCE(ultima_duracion.duracion_nueva_meses, c.duracion_meses)* INTERVAL '1 month'
        )::date < CURRENT_DATE
    ) AS esta_vencida
-- -------------------------------------------------------------------------
-- 8. TABLAS PRINCIPALES Y RELACIONES
-- -------------------------------------------------------------------------

FROM condena AS c
-- Relacionamos la condena con el acusado correspondiente.
INNER JOIN acusado AS a
    ON a.id_acusado = c.id_acusado
-- Obtenemos los datos personales del acusado.
INNER JOIN persona AS p
    ON p.dni = a.dni
-- Obtenemos la causa judicial para conocer su secretaria.
INNER JOIN causaJudicial AS cj
    ON cj.numero_registro = a.numero_registro

-- -------------------------------------------------------------------------
-- 9. ULTIMO TRASLADO
-- -------------------------------------------------------------------------
-- Esta subconsulta busca el identificador de la ultima modificacion de tipo Traslado correspondiente a cada condena.
--
-- Luego relacionamos ese identificador con modificacionCondena para
-- recuperar el destino informado en ese traslado.
--
-- LEFT: se conservan todas las filas de la izquierda. Si una condena no tiene fila que cumpla el ON, igual aparece, con todas las columnas de la derecha en NULL.

LEFT JOIN modificacionCondena AS ultimo_traslado
    ON ultimo_traslado.id_modificacion = (
        SELECT m.id_modificacion
        FROM modificacionCondena AS m
        WHERE m.id_condena = c.id_condena
          AND m.tipo = 'Traslado'
        ORDER BY m.fecha DESC, m.id_modificacion DESC
        LIMIT 1
    )
-- -------------------------------------------------------------------------
-- 10. ULTIMA EXTENSION O REDUCCION
-- -------------------------------------------------------------------------
-- Igual que con el ultimo traslado, esta subconsulta busca el identificador
-- de la ultima modificacion de tipo Extension o Reduccion de cada condena.
--
-- Luego relacionamos ese identificador con modificacionCondena para
-- recuperar la duracion_nueva_meses informada en esa modificacion.

LEFT JOIN modificacionCondena AS ultima_duracion
    ON ultima_duracion.id_modificacion = (
        SELECT m.id_modificacion
        FROM modificacionCondena AS m
        WHERE m.id_condena = c.id_condena
          AND m.tipo IN ('Extension', 'Reduccion')
        ORDER BY m.fecha DESC, m.id_modificacion DESC
        LIMIT 1
    )
-- -------------------------------------------------------------------------
-- 11. RESUMEN DE MODIFICACIONES
-- -------------------------------------------------------------------------
-- Esta subconsulta agrupa las modificaciones por condena.
-- COUNT cuenta cuantas modificaciones existen de cada tipo.
--
-- GROUP BY genera un resumen por cada id_condena.
-- CASE permite contar solamente las filas que cumplen cada condicion.
LEFT JOIN (
    SELECT
        m.id_condena,

        COUNT(
            CASE
                WHEN m.tipo = 'Extension' THEN 1
            END
        ) AS cantidad_extensiones,

        COUNT(
            CASE
                WHEN m.tipo = 'Reduccion' THEN 1
            END
        ) AS cantidad_reducciones,

        COUNT(
            CASE
                WHEN m.tipo = 'Traslado' THEN 1
            END
        ) AS cantidad_traslados,

        COUNT(
            CASE
                WHEN m.tipo = 'Traslado'
                 AND m.id_unidad IS NOT NULL
                THEN 1
            END
        ) AS cantidad_traslados_unidad

    FROM modificacionCondena AS m
    GROUP BY m.id_condena

) AS resumen
    ON resumen.id_condena = c.id_condena;

-- =============================================================================
--  v_personas_condenadas_y_sobreseidas
-- =============================================================================
--
-- Objetivo:
-- Mostrar las personas que hayan sido condenadas y sobreseidas en algun
-- momento (en distintas causas, dado que trg_validar_transicion_estado no
-- permite pasar de Condenado a Sobreseido dentro de la misma acusacion).
--
-- Devuelve:
--   - dni
--   - apellidos
--   - nombres
--   - veces_condenada
--   - veces_sobreseida
-- =============================================================================

CREATE OR REPLACE VIEW v_personas_condenadas_y_sobreseidas AS

SELECT
    p.dni,
    p.apellidos,
    p.nombres,
    COUNT(CASE WHEN h.estado = 'Condenado'::T_EstadoAcusado THEN 1 END) AS veces_condenada,
    COUNT(CASE WHEN h.estado = 'Sobreseido'::T_EstadoAcusado THEN 1 END) AS veces_sobreseida
FROM persona AS p
INNER JOIN acusado AS a
    ON a.dni = p.dni
INNER JOIN historialEstadoAcusado AS h
    ON h.id_acusado = a.id_acusado
GROUP BY
    p.dni
HAVING
	-- Se repite el conteo porque HAVING se evalua antes que el SELECT
    COUNT(CASE WHEN h.estado = 'Condenado'::T_EstadoAcusado THEN 1 END) >= 1
    AND 
	COUNT(CASE WHEN h.estado = 'Sobreseido'::T_EstadoAcusado THEN 1 END) >= 1;

-- =============================================================================
-- Vista: v_causas_con_familiares
--
-- Objetivo:
-- Mostrar los pares de involucrados de una misma causa (acusados, juez y
-- secretario) unidos por un parentesco directo, en cualquiera de los dos
-- sentidos en que se haya cargado en la tabla familiar.
--
-- Devuelve una fila por par, respetando la semantica de familiar:
--   familiar es <parentesco> de persona.
-- =============================================================================

CREATE OR REPLACE VIEW v_causas_con_familiares AS

-- Unificamos todos los participantes relevantes de cada causa con su rol.
WITH involucrados AS (
    SELECT
        a.numero_registro,
        a.dni,
        'Acusado'::TEXT AS rol
    FROM acusado AS a

    UNION ALL

    SELECT
        cj.numero_registro,
        cj.dni_juez AS dni,
        'Juez'::TEXT AS rol
    FROM causaJudicial AS cj

    UNION ALL

    SELECT
        cj.numero_registro,
        cj.dni_secretario AS dni,
        'Secretario'::TEXT AS rol
    FROM causaJudicial AS cj
)

SELECT
    i1.numero_registro,
    cj.caratula,
    i1.dni AS dni_persona,
    p1.apellidos || ', ' || p1.nombres AS persona,
    i1.rol AS rol_persona,
    f.parentesco,
    i2.dni AS dni_familiar,
    p2.apellidos || ', ' || p2.nombres AS familiar,
    i2.rol AS rol_familiar
FROM involucrados AS i1
-- Otro involucrado distinto dentro de la misma causa
INNER JOIN involucrados AS i2
    ON i2.numero_registro = i1.numero_registro
   AND i2.dni <> i1.dni
-- Vinculo directo en la tabla familiar (se evalua en ambos sentidos al cruzar i1 e i2)
INNER JOIN familiar AS f
    ON f.dni_persona = i1.dni
   AND f.dni_familiar = i2.dni
-- Datos descriptivos de la causa y de ambas personas
INNER JOIN causaJudicial AS cj
    ON cj.numero_registro = i1.numero_registro
INNER JOIN persona AS p1
    ON p1.dni = i1.dni
INNER JOIN persona AS p2
    ON p2.dni = i2.dni
-- Evita duplicar pares cargados en los dos sentidos, sin perder los de un solo sentido
WHERE f.dni_persona < f.dni_familiar
   OR NOT EXISTS (
       SELECT 1
       FROM familiar AS f2
       WHERE f2.dni_persona = f.dni_familiar
         AND f2.dni_familiar = f.dni_persona
   )
ORDER BY
    i1.numero_registro,
    i1.dni,
    i2.dni;
