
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
--
-- LEFT JOIN permite conservar condenas sin extensiones ni reducciones.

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
-- 12. CONSULTAS DE PRUEBA  *** TEMPORALES ***
--
-- BORRAR TODO LO QUE SIGUE ANTES DEL MERGE A main.
-- (Las pruebas definitivas van en 07_pruebas.sql.)
--
-- Los resultados esperados corresponden a los datos de 03_carga_datos.sql,
-- que usan fechas relativas a CURRENT_DATE, por lo que se mantienen en el
-- tiempo.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 12.1 Toda la vista (15 filas, una por condena)
-- -----------------------------------------------------------------------------
SELECT *
FROM v_condena_vigente
ORDER BY id_condena;

-- -----------------------------------------------------------------------------
-- 12.2 Los tres casos conocidos de la issue T47
-- Esperado:
--   condena  2: duracion_vigente 36, Unidad, unidad 1, 0 ext, 0 red, 0 traslados.
--   condena  3: duracion_vigente 50 (original 48), Unidad, 3 ext, 3 red, 0 traslados.
--   condena 10: Domiciliaria, id_domicilio_vigente 23, id_unidad_vigente NULL,
--               1 traslado, 0 traslados a unidad (era Unidad, pasa a domicilio).
-- -----------------------------------------------------------------------------
SELECT id_condena, duracion_vigente, modalidad_vigente,
       id_unidad_vigente, id_domicilio_vigente,
       cantidad_extensiones, cantidad_reducciones,
       cantidad_traslados, cantidad_traslados_unidad
FROM v_condena_vigente
WHERE id_condena IN (2, 3, 10)
ORDER BY id_condena;

-- -----------------------------------------------------------------------------
-- 12.3 Casos borde de activa / vencida
-- Esperado (esta_activa, esta_vencida):
--   condena  1: t, f   (domiciliaria en curso)
--   condena  7: f, t   (vencida y dada de baja)
--   condena 12: f, f   (domiciliaria con baja, todavia no vencida)
--   condena 13: t, t   (domiciliaria vencida SIN baja: sigue activa)
--   condena 14: f, f   (todavia no empezo)
-- -----------------------------------------------------------------------------
SELECT id_condena, fecha_inicio, fecha_baja, fecha_fin_vigente,
       esta_activa, esta_vencida
FROM v_condena_vigente
WHERE id_condena IN (1, 7, 12, 13, 14)
ORDER BY id_condena;

-- -----------------------------------------------------------------------------
-- 12.4 fecha_fin_original vs fecha_fin_vigente
-- Solo difieren las condenas con extensiones o reducciones.
-- Esperado: 5 filas (condenas 3, 4, 5, 6 y 9).
-- -----------------------------------------------------------------------------
SELECT id_condena, fecha_fin_original, fecha_fin_vigente
FROM v_condena_vigente
WHERE fecha_fin_original <> fecha_fin_vigente
ORDER BY id_condena;

-- -----------------------------------------------------------------------------
-- 12.5 Consulta B: al menos 5 extensiones o reducciones (los traslados no suman)
-- Esperado: secretaria 1 -> condenas 3 (6) y 5 (5); secretaria 2 -> condena 6 (5).
-- La condena 4 (4 modificaciones + 3 traslados) NO debe aparecer.
-- -----------------------------------------------------------------------------
SELECT id_secretaria, id_condena, dni,
       cantidad_extensiones + cantidad_reducciones AS total_ext_red
FROM v_condena_vigente
WHERE cantidad_extensiones + cantidad_reducciones >= 5
ORDER BY id_secretaria, id_condena;

-- -----------------------------------------------------------------------------
-- 12.6 Consulta D: personas en prision domiciliaria hoy
-- Esperado: 3 (condenas 1, 8 y 10).
-- No cuentan: 11 (domicilio -> unidad), 12 (con baja), 13 (vencida),
-- 14 (todavia no empezo).
-- -----------------------------------------------------------------------------
SELECT COUNT(DISTINCT dni) AS personas_en_prision_domiciliaria
FROM v_condena_vigente
WHERE esta_activa
  AND NOT esta_vencida
  AND id_domicilio_vigente IS NOT NULL;

-- -----------------------------------------------------------------------------
-- 12.7 Consulta F: condenas vencidas con mas de 3 traslados a unidad
-- Esperado: 2 filas (condenas 6 y 7).
-- Quedan afuera: la 4 (solo 3 traslados) y la 9 (4 traslados pero su extension
-- la lleva al futuro, todavia no vencio).
-- -----------------------------------------------------------------------------
SELECT id_condena, dni, fecha_fin_original, fecha_fin_vigente,
       cantidad_traslados_unidad, id_unidad_vigente, fecha_baja
FROM v_condena_vigente
WHERE esta_vencida
  AND cantidad_traslados_unidad > 3
ORDER BY id_condena;
