-- =============================================================================
-- 06_usuarios_permisos.sql
-- Sistema de Justicia - TP Final de Base de Datos (UADER, 2026)
-- =============================================================================
--
-- -----------------------------------------------------------------------------
--   Usuario        Rol de grupo        Para qué sirve
--   -------------  ------------------  ---------------------------------------
--   usr_admin      rol_administrador   Administra: estructura, catálogos y
--                                      permisos.
--   usr_operador   rol_operador        Trabajo diario: registra causas,
--                                      acusados, condenas, etc.
--   usr_auditor    rol_consulta        Solo lectura: mira todo y no cambia nada.
--
-- =============================================================================
-- 0. (OPCIONAL) BORRAR TODO PARA EMPEZAR DE CERO
-- =============================================================================
-- Solo si querés partir desde cero. Sacá los "--" SOLO de las 6 líneas que
-- empiezan con DROP (las de más abajo) y ejecutalas.
-- Se borran primero los usuarios y después los grupos.
-- El comando de eliminación es el que se ve en la clase (diapositiva 11).
-- Falla si al rol ya se le dieron permisos sobre tablas: cuando exista la
-- tarea de permisos, habrá que quitárselos antes con REVOKE.
--
-- DROP USER IF EXISTS usr_admin;
-- DROP USER IF EXISTS usr_operador;
-- DROP USER IF EXISTS usr_auditor;
-- DROP ROLE IF EXISTS rol_administrador;
-- DROP ROLE IF EXISTS rol_operador;
-- DROP ROLE IF EXISTS rol_consulta;


-- =============================================================================
-- 1. ROLES DE GRUPO
-- =============================================================================
-- A) Se crean primero los grupos, porque los usuarios se agregan a ellos después.
--
-- "DO $$ ... $$" permite ejecutar bloques de código con lógica condicional (IF).
-- Se utiliza para crear los roles únicamente si todavía no existen.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_administrador') THEN
        CREATE ROLE rol_administrador;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_operador') THEN
        CREATE ROLE rol_operador;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_consulta') THEN
        CREATE ROLE rol_consulta;
    END IF;
END
$$;

-- B) Establecer las restricciones de seguridad de los roles funcionales.
--
--   NOLOGIN        NO puede iniciar sesión. Es solo un grupo para juntar
--                  permisos, no una cuenta para conectarse.
--
--   NOSUPERUSER    NO es superusuario. Un superusuario se saltea TODOS los
--                  controles de permisos. Nadie del sistema debe serlo (solo "postgres").
--
--   NOCREATEDB     NO puede crear bases de datos nuevas.
--
--   NOCREATEROLE   NO puede crear ni modificar otros roles. Si pudiera, podría
--                  fabricarse una cuenta con más permisos de los que tiene.
ALTER ROLE rol_administrador NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE rol_operador      NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE rol_consulta      NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;


-- =============================================================================
-- 2. USUARIOS
-- =============================================================================
-- Son las cuentas que pueden iniciar sesión en PostgreSQL.
--
-- A) Crear los usuarios SOLO si no existen.

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_admin') THEN
        CREATE USER usr_admin;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_operador') THEN
        CREATE USER usr_operador;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_auditor') THEN
        CREATE USER usr_auditor;
    END IF;
END
$$;

-- B) Establecer las restricciones para de los usuarios. A diferencia de los roles de grupo,
--    los usuarios SÍ pueden iniciar sesión (LOGIN).

--    PASSWORD asigna la contraseña con la que el usuario se conecta. PostgreSQL
--    no la guarda tal cual: guarda una versión cifrada (hash).

ALTER USER usr_admin    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD 'Admin2026';
ALTER USER usr_operador LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD 'Operador2026';
ALTER USER usr_auditor  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD 'Auditor2026';


-- =============================================================================
-- 3. ASIGNAR CADA USUARIO A SU GRUPO
-- =============================================================================
--
-- Esta instrucción establece la pertenencia del usuario a un rol funcional.
-- De esta manera, el usuario hereda los permisos asignados al grupo,
-- incluidos los que se otorguen posteriormente.

GRANT rol_administrador TO usr_admin;
GRANT rol_operador      TO usr_operador;
GRANT rol_consulta      TO usr_auditor;

-- =============================================================================
-- 4. PERMISOS DE rol_administrador
-- =============================================================================
-- Estos permisos se asignan al GRUPO rol_administrador. Los hereda cada
-- usuario que pertenezca a él (usr_admin).
--
-- DECISIÓN TOMADO DURANTE DESAROLLO: el administrador NO hace cambios de estructura
-- (agregar columnas, crear o borrar tablas, apagar triggers). Eso queda solo
-- para "postgres", que es quien creó las tablas y sigue siendo su DUEÑO.


GRANT SELECT, INSERT, UPDATE, DELETE ON
    juez, secretaria, secretario, fiscalia, unidadCarcelaria,
    persona, domicilio, familiar, duenioDomicilio,
    causaJudicial, acusado, historialEstadoAcusado, condena, modificacionCondena
TO rol_administrador;

-- Las vistas (consultas guardadas con nombre) solo se leen: SELECT.
GRANT SELECT ON v_condena_vigente                   TO rol_administrador;
GRANT SELECT ON v_personas_condenadas_y_sobreseidas TO rol_administrador;

-- Las funciones y el procedimiento se ejecutan: EXECUTE.
-- Entre paréntesis va el tipo de cada parámetro: así PostgreSQL sabe de cuál
-- se trata (podría haber dos funciones con el mismo nombre y distintos datos).
GRANT EXECUTE ON FUNCTION  fn_condenados_con_modificaciones(INTEGER) TO rol_administrador;
GRANT EXECUTE ON FUNCTION  fn_calcular_edad(DATE)                    TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_registrar_condena(INTEGER, T_Modalidad, INTEGER, DATE, INTEGER)
    TO rol_administrador;


-- Vistas pendientes:
-- GRANT SELECT ON v_causas_con_familiares           TO rol_administrador;
-- GRANT SELECT ON v_condenas_vencidas_con_traslados TO rol_administrador;
--
-- Funciones pendientes (si al crearlas cambian los parámetros, ajustar los
-- tipos entre paréntesis):
-- GRANT EXECUTE ON FUNCTION fn_causas_por_estado(INTEGER)      TO rol_administrador;
-- GRANT EXECUTE ON FUNCTION fn_cantidad_prision_domiciliaria() TO rol_administrador;

-- =============================================================================
-- 5. PERMISOS DE rol_operador
-- =============================================================================
-- Estos permisos se asignan al GRUPO rol_operador. Los hereda cada usuario que
-- pertenezca a él (hoy, usr_operador).
--
-- El operador es quien hace el trabajo diario: carga personas, causas,
-- acusados y condenas. El operador recibe solo lo que necesita para trabajar.
--
--   Tablas                                  Permiso del operador
--   --------------------------------------  ---------------------------------
--   Catálogos (juez, secretaria,            Solo leer.
--   secretario, fiscalia, unidadCarcelaria)
--   Resto de las tablas (9)                 Leer y agregar filas, y modificar
--                                           SOLO unas pocas columnas.
--   Vistas                                  Leer.
--   Funciones y sp_registrar_condena        Ejecutar.
--   BORRAR filas (DELETE)                   Nunca, en ninguna tabla.
--   Cambios de estructura                   Nunca.
--
-- A) PARTIR DE CERO

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM rol_operador;

-- B) ASIGNAR PERMISO DE SOLO LECTURA
-- 
-- El operador los consulta para cargar causas, pero no los cambia: de eso se
-- encarga el administrador.
GRANT SELECT ON juez, secretaria, secretario, fiscalia, unidadCarcelaria
TO rol_operador;

-- C) TABLAS DE TRABAJO: LEER Y AGREGAR
--
-- Fijate que NO se da DELETE: el operador no puede borrar nada. Si se
-- equivoca, el error se corrige con un UPDATE permitido o lo
-- resuelve el administrador.
GRANT SELECT, INSERT ON
    persona, domicilio, familiar, duenioDomicilio,
    causaJudicial, acusado, historialEstadoAcusado, condena, modificacionCondena
TO rol_operador;

-- D) MODIFICAR SOLO ALGUNAS COLUMNAS

-- El operador no puede borrar nada. Si se equivoca, el error se corrige con un UPDATE.
-- Solo puede modificar las columnas que se listan a continuacion.

-- Persona: datos que cambian con el tiempo.
GRANT UPDATE (estado_civil, nivel_educacion, profesion, id_domicilio_principal)
ON persona TO rol_operador;

-- Dueño de un domicilio: poder cerrar el período de propiedad.
GRANT UPDATE (fecha_fin) ON duenioDomicilio TO rol_operador;

-- Causa y acusado: poder cargar la fecha de resolución.
GRANT UPDATE (fecha_resolucion) ON causaJudicial TO rol_operador;
GRANT UPDATE (fecha_resolucion) ON acusado       TO rol_operador;

-- Condena: no se borra, se da de baja (fecha y motivo).
GRANT UPDATE (fecha_baja, motivo_baja) ON condena TO rol_operador;


-- Vistas: SELECT.
GRANT SELECT ON v_condena_vigente                   TO rol_operador;
GRANT SELECT ON v_personas_condenadas_y_sobreseidas TO rol_operador;
-- Vistas pendientes:
-- GRANT SELECT ON v_causas_con_familiares           TO rol_operador;
-- GRANT SELECT ON v_condenas_vencidas_con_traslados TO rol_operador;

-- Funciones y procedimiento: EXECUTE.
GRANT EXECUTE ON FUNCTION  fn_condenados_con_modificaciones(INTEGER) TO rol_operador;
GRANT EXECUTE ON FUNCTION  fn_calcular_edad(DATE)                    TO rol_operador;
GRANT EXECUTE ON PROCEDURE sp_registrar_condena(INTEGER, T_Modalidad, INTEGER, DATE, INTEGER) TO rol_operador;
-- Funciones pendientes (ajustar los tipos si al crearlas cambian):
-- GRANT EXECUTE ON FUNCTION fn_causas_por_estado(INTEGER)      TO rol_operador;
-- GRANT EXECUTE ON FUNCTION fn_cantidad_prision_domiciliaria() TO rol_operador;

-- =============================================================================
-- 6. PERMISOS DE rol_consulta
-- =============================================================================
-- El auditor puede consultar la información del sistema, pero no modificarla.
-- Tampoco puede ejecutar procedimientos que alteren los datos.
--
-- A) PARTIR DE CERO

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM rol_consulta;

-- B) PERMISOS DE LECTURA SOBRE LAS 14 TABLAS

GRANT SELECT ON
    juez, secretaria, secretario, fiscalia, unidadCarcelaria,
    persona, domicilio, familiar, duenioDomicilio,
    causaJudicial, acusado, historialEstadoAcusado, condena, modificacionCondena
TO rol_consulta;

-- C) PERMISOS DE LECTURA SOBRE LAS VISTAS

GRANT SELECT ON
    v_condena_vigente,
    v_personas_condenadas_y_sobreseidas
TO rol_consulta;

-- Vistas pendientes:
-- GRANT SELECT ON v_causas_con_familiares,
--                 v_condenas_vencidas_con_traslados
-- TO rol_consulta;

-- D) FUNCIONES DE CONSULTA

GRANT EXECUTE ON FUNCTION fn_condenados_con_modificaciones(INTEGER) TO rol_consulta;
GRANT EXECUTE ON FUNCTION fn_calcular_edad(DATE) TO rol_consulta;
-- Funciones pendientes (ajustar los tipos si al crearlas cambian):
-- GRANT EXECUTE ON FUNCTION fn_causas_por_estado(INTEGER)      TO rol_consulta;
-- GRANT EXECUTE ON FUNCTION fn_cantidad_prision_domiciliaria() TO rol_consulta;

-- E) RESTRINGIR LA EJECUCIÓN DEL PROCEDIMIENTO

REVOKE EXECUTE ON PROCEDURE
    sp_registrar_condena(INTEGER, T_Modalidad, INTEGER, DATE, INTEGER)
FROM PUBLIC, rol_consulta;
