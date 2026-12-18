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

ALTER USER usr_admin    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER USER usr_operador LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER USER usr_auditor  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;


-- =============================================================================
-- 3. ASIGNAR CADA USUARIO A SU GRUPO
-- =============================================================================
-- GRANT <grupo> TO <usuario>; -> Asigna el usuario como miembro del grupo.
--
-- Esta instrucción establece la pertenencia del usuario a un rol funcional.
-- De esta manera, el usuario hereda los permisos asignados al grupo,
-- incluidos los que se otorguen posteriormente.
--
-- Cada usuario se asigna al grupo correspondiente según su función
-- dentro del sistema.

GRANT rol_administrador TO usr_admin;
GRANT rol_operador      TO usr_operador;
GRANT rol_consulta      TO usr_auditor;



