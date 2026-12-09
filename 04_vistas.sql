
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
--   - Fecha de fin vigente.
--   - Cantidad de extensiones, reducciones y traslados.
--   - Estado de vigencia de la condena.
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

    -- Buscamos la ultima modificacion de tipo Extension o Reduccion.
    -- Si existe, tomamos su duracion_nueva_meses.
    -- Si no existe ninguna modificacion de duracion, usamos la duracion original.

    COALESCE(
        (
            SELECT m.duracion_nueva_meses
            FROM modificacionCondena m
            WHERE m.id_condena = c.id_condena
              AND m.tipo IN ('Extension', 'Reduccion')
            ORDER BY m.fecha DESC, m.id_modificacion DESC
            LIMIT 1
        ),
        c.duracion_meses
    ) AS duracion_vigente,


    -- -------------------------------------------------------------------------
    -- 3. MODALIDAD VIGENTE
    -- -------------------------------------------------------------------------

    -- Buscamos el ultimo traslado registrado para la condena.
    --
    -- Si no hubo traslados, conservamos la modalidad original.
    -- Si el ultimo traslado tiene domicilio, la modalidad es Domiciliaria.
    -- En caso contrario, la modalidad es Unidad.

    CASE
        WHEN ultimo_traslado.id_modificacion IS NULL
            THEN c.modalidad

        WHEN ultimo_traslado.id_domicilio IS NOT NULL
            THEN 'Domiciliaria'::T_Modalidad

        ELSE 'Unidad'::T_Modalidad
    END AS modalidad_vigente,


    -- -------------------------------------------------------------------------
    -- 4. DESTINO VIGENTE
    -- -------------------------------------------------------------------------

    -- Si hubo un traslado, tomamos el destino del ultimo traslado.
    -- Si no hubo traslados, conservamos el destino original de la condena.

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

    -- Calculamos la fecha de finalizacion utilizando la duracion vigente.
    --
    -- La fecha_fin original de condena no se modifica.
    -- Por eso, cuando hubo una extension o reduccion, debemos calcular
    -- nuevamente la fecha de fin a partir de fecha_inicio y duracion_vigente.

    (
        c.fecha_inicio
        +
        COALESCE(
            (
                SELECT m.duracion_nueva_meses
                FROM modificacionCondena m
                WHERE m.id_condena = c.id_condena
                  AND m.tipo IN ('Extension', 'Reduccion')
                ORDER BY m.fecha DESC, m.id_modificacion DESC
                LIMIT 1
            ),
            c.duracion_meses
        ) * INTERVAL '1 month'
    )::date AS fecha_fin_vigente,


    -- -------------------------------------------------------------------------
    -- 6. CANTIDAD DE MODIFICACIONES
    -- -------------------------------------------------------------------------

    -- Obtenemos la cantidad de extensiones, reducciones y traslados
    -- registrados para cada condena.
    --
    -- COALESCE permite mostrar 0 cuando una condena no tiene modificaciones.

    COALESCE(resumen.cantidad_extensiones, 0) AS cantidad_extensiones,
    COALESCE(resumen.cantidad_reducciones, 0) AS cantidad_reducciones,
    COALESCE(resumen.cantidad_traslados, 0) AS cantidad_traslados,

    -- Contamos solamente los traslados cuyo destino es una unidad carcelaria.
    -- Los traslados a domicilio no se incluyen en este contador.

    COALESCE(resumen.cantidad_traslados_unidad, 0)
        AS cantidad_traslados_unidad


-- -------------------------------------------------------------------------
-- 7. TABLAS PRINCIPALES Y RELACIONES
-- -------------------------------------------------------------------------

FROM condena c

-- Relacionamos la condena con el acusado correspondiente.
INNER JOIN acusado a
    ON a.id_acusado = c.id_acusado

-- Obtenemos los datos personales del acusado.
INNER JOIN persona p
    ON p.dni = a.dni

-- Obtenemos la causa judicial para conocer su secretaria.
INNER JOIN causaJudicial cj
    ON cj.numero_registro = a.numero_registro


-- -------------------------------------------------------------------------
-- 8. ULTIMO TRASLADO
-- -------------------------------------------------------------------------

-- Esta subconsulta busca el identificador de la ultima modificacion
-- de tipo Traslado correspondiente a cada condena.
--
-- Luego relacionamos ese identificador con modificacionCondena para
-- recuperar el destino informado en ese traslado.
--
-- LEFT JOIN permite conservar condenas que nunca tuvieron traslados.

LEFT JOIN modificacionCondena ultimo_traslado
    ON ultimo_traslado.id_modificacion = (
        SELECT m.id_modificacion
        FROM modificacionCondena m
        WHERE m.id_condena = c.id_condena
          AND m.tipo = 'Traslado'
        ORDER BY m.fecha DESC, m.id_modificacion DESC
        LIMIT 1
    )


-- -------------------------------------------------------------------------
-- 9. RESUMEN DE MODIFICACIONES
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

    FROM modificacionCondena m
    GROUP BY m.id_condena

) resumen
    ON resumen.id_condena = c.id_condena;


-- =============================================================================
-- 10. CONSULTA DE LA VISTA
-- =============================================================================

-- La vista se puede consultar como si fuera una tabla.
-- En esta consulta mostramos todas las condenas ordenadas por identificador.

SELECT *
FROM v_condena_vigente
ORDER BY id_condena;