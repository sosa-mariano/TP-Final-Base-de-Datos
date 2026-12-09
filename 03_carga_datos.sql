-- =============================================================================
-- 03_carga_datos.sql
-- Sistema de Justicia - TP Final de Base de Datos (UADER, 2026)
--
-- Carga de datos de prueba de las 14 tablas
-- (plan de implementacion, secciones 9.1 a 9.7).
--
-- Antes de ejecutar: correr 01_crear_db.sql y 02_triggers.sql.
-- Para volver a cargar:  00_reset.sql  ->  03_carga_datos.sql
-- La carga pasa por los CHECK y por los triggers: no se desactiva ninguno.
-- Todo el poblado corre dentro de un unico bloque DO, o sea en una sola
-- transaccion: si cualquier sentencia falla, se deshace todo (no queda nada a
-- medias) y se muestra el error. Ejecutar el script completo de una vez.
-- =============================================================================

DO $$
DECLARE
    v_filas BIGINT;
BEGIN

-- =============================================================================
-- 1. DOMICILIO (40 filas)
-- Plan 9.2: 15 institucionales (5 secretarias, 5 fiscalias, 5 unidades) y 25 particulares.
-- =============================================================================

INSERT INTO domicilio
    (id_domicilio, calle, numero, piso, departamento, localidad, provincia, codigo_postal)
VALUES
    -- ---------------------------------------------------------------------
    -- Particulares (1-25)
    -- ---------------------------------------------------------------------
    -- Concepcion del Uruguay (6)
    ( 1, 'Sarmiento',          '1240', NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    ( 2, 'Mitre',              '387',  '2',  'B',  'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    ( 3, 'Los Ceibos',         'S/N',  NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    ( 4, 'Alberdi',            '952',  NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    ( 5, 'Moreno',             '418',  '1',  'A',  'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    ( 6, 'Urquiza',            '2105', NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    -- Parana (5)
    ( 7, 'Belgrano',           '1530', NULL, NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    ( 8, 'Corrientes',         '675',  '3',  'C',  'Paraná',                 'Entre Ríos', 'E3100'),
    ( 9, 'Rivadavia',          '2210', NULL, NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    (10, 'Laprida',            '340',  '5',  'D',  'Paraná',                 'Entre Ríos', 'E3100'),
    (11, 'Avenida Ramírez',    '1890', NULL, NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    -- Gualeguaychu (3)
    (12, 'Italia',             '715',  NULL, NULL, 'Gualeguaychú',           'Entre Ríos', 'E2820'),
    (13, 'Bolívar',            '1022', '4',  'A',  'Gualeguaychú',           'Entre Ríos', 'E2820'),
    (14, 'Pellegrini',         '258',  NULL, NULL, 'Gualeguaychú',           'Entre Ríos', 'E2820'),
    -- Concordia (3)
    (15, 'Entre Ríos',         '1340', NULL, NULL, 'Concordia',              'Entre Ríos', 'E3200'),
    (16, 'Hipólito Yrigoyen',  '567',  '2',  'B',  'Concordia',              'Entre Ríos', 'E3200'),
    (17, 'Los Jazmines',       '890',  NULL, NULL, 'Concordia',              'Entre Ríos', 'E3200'),
    -- Colon (2)
    (18, 'Paso',               '460',  NULL, NULL, 'Colón',                  'Entre Ríos', 'E3280'),
    (19, '25 de Mayo',         '1175', '1',  'A',  'Colón',                  'Entre Ríos', 'E3280'),
    -- Gualeguay (2)
    (20, 'Jujuy',              '630',  NULL, NULL, 'Gualeguay',              'Entre Ríos', 'E2840'),
    (21, 'Quintana',           'S/N',  NULL, NULL, 'Gualeguay',              'Entre Ríos', 'E2840'),
    -- Villaguay (2)
    (22, 'Garibaldi',          '912',  NULL, NULL, 'Villaguay',              'Entre Ríos', 'E3240'),
    (23, 'Alsina',             '345',  '2',  'C',  'Villaguay',              'Entre Ríos', 'E3240'),
    -- Victoria (1)
    (24, 'Laprida',            '1480', NULL, NULL, 'Victoria',               'Entre Ríos', 'E3153'),
    -- Nogoya (1)
    (25, 'Maipú',              '720',  NULL, NULL, 'Nogoyá',                 'Entre Ríos', 'E3150'),

    -- ---------------------------------------------------------------------
    -- Secretarias (26-30): Parana, Concepcion del Uruguay, Gualeguaychu,
    --                      Concordia, Colon
    -- ---------------------------------------------------------------------
    (26, 'General Ramírez',    '100',  '1',  NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    (27, 'Galarza',            '305',  NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    (28, 'Ayacucho',           '150',  '2',  NULL, 'Gualeguaychú',           'Entre Ríos', 'E2820'),
    (29, 'Buenos Aires',       '421',  NULL, NULL, 'Concordia',              'Entre Ríos', 'E3200'),
    (30, 'Avenida Artigas',    '890',  '1',  NULL, 'Colón',                  'Entre Ríos', 'E3280'),

    -- ---------------------------------------------------------------------
    -- Fiscalias (31-35): Parana, Concepcion del Uruguay, Concordia,
    --                    Gualeguay, Villaguay
    -- ---------------------------------------------------------------------
    (31, 'Córdoba',            '225',  '1',  NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    (32, 'Francia',            '612',  NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    (33, 'La Rioja',           '380',  '2',  NULL, 'Concordia',              'Entre Ríos', 'E3200'),
    (34, 'San Martín',         '540',  NULL, NULL, 'Gualeguay',              'Entre Ríos', 'E2840'),
    (35, 'Rivadavia',          '275',  '1',  NULL, 'Villaguay',              'Entre Ríos', 'E3240'),

    -- ---------------------------------------------------------------------
    -- Unidades carcelarias (36-40): Concepcion del Uruguay, Parana,
    --                               Gualeguaychu, Concordia, Victoria
    -- (en las afueras: camino rural con kilometro como numero)
    -- ---------------------------------------------------------------------
    (36, 'Camino del Alambrado', 'Km 4', NULL, NULL, 'Concepción del Uruguay', 'Entre Ríos', 'E3260'),
    (37, 'Camino de los Talas',  'Km 9', NULL, NULL, 'Paraná',                 'Entre Ríos', 'E3100'),
    (38, 'Camino de la Costa',   'Km 3', NULL, NULL, 'Gualeguaychú',           'Entre Ríos', 'E2820'),
    (39, 'Camino del Arroyo',    'Km 6', NULL, NULL, 'Concordia',              'Entre Ríos', 'E3200'),
    (40, 'Camino de las Islas',  'Km 7', NULL, NULL, 'Victoria',               'Entre Ríos', 'E3153');

-- =============================================================================
-- 2. PERSONA (46 filas)
-- Plan 9.2: 5 jueces + 5 secretarios + 22 acusados + 14 mas (familiares,
--           duenios de domicilios y encargados).
--
-- MAPA DE ROLES (el DNI se asigna por bloques de rol (juez, secretaria, secretario, fiscalia, acusado, familiar ...):
--
-- Reparto de datos:
--   * Nacionalidad: 36 argentinos, 4 uruguayos, 2 paraguayos, 2 brasileros,
--     1 chileno y 1 boliviano (los 6 valores del enumerado).
--   * Domicilio principal: 42 de las 46 personas tienen uno, dentro de los
--     particulares (1 al 25), compartido entre familiares o convivientes; los 25
--     tienen al menos un residente y nadie vive en los institucionales (26 al 40).
--     Sin domicilio principal (NULL): 31000005, 40000004, 50000021 y 50000022.
--   * Fechas de nacimiento relativas a la fecha de ejecucion (plan 9.7), para que
--     la edad no cambie con el paso del tiempo. Todas las personas son adultas, y
--     cada padre o madre es muy mayor que su hijo (trg_validar_familiar exige 12
--     anios como minimo).
--   * Nivel educativo: se usan 9 de los 10 valores ('Inicial' no es verosimil
--     para un adulto). Los 4 estados civiles estan representados.
-- =============================================================================

INSERT INTO persona
    (dni, nombres, apellidos, fecha_nacimiento, nacionalidad, estado_civil,
     nivel_educacion, profesion, id_domicilio_principal)
VALUES
    -- ---------------------------------------------------------------------
    -- Jueces (10000001 - 10000005)
    -- ---------------------------------------------------------------------
    (10000001, 'Ricardo Daniel',   'Fontana',   (CURRENT_DATE - INTERVAL '58 years 3 months 14 days')::date,  'Argentino', 'Casado',     'UniversitarioCompleto', 'Juez',  7),
    (10000002, 'Marta Beatriz',    'Olivera',   (CURRENT_DATE - INTERVAL '54 years 9 months 2 days')::date,   'Argentino', 'Divorciado', 'UniversitarioCompleto', 'Jueza', 12),
    (10000003, 'Héctor Raúl',      'Benítez',   (CURRENT_DATE - INTERVAL '51 years 1 month 20 days')::date,   'Argentino', 'Casado',     'UniversitarioCompleto', 'Juez',  15),
    (10000004, 'Silvia Graciela',  'Paredes',   (CURRENT_DATE - INTERVAL '47 years 6 months 9 days')::date,   'Argentino', 'Casado',     'UniversitarioCompleto', 'Jueza',  2),
    (10000005, 'Gustavo Adolfo',   'Lencina',   (CURRENT_DATE - INTERVAL '44 years 11 months 27 days')::date, 'Argentino', 'Soltero',    'UniversitarioCompleto', 'Juez',  18),

    -- ---------------------------------------------------------------------
    -- Secretarios (20000001 - 20000005): el 2000000N, de la secretaria N
    -- ---------------------------------------------------------------------
    (20000001, 'Pablo Andrés',     'Giménez',   (CURRENT_DATE - INTERVAL '45 years 2 months 5 days')::date,   'Argentino', 'Casado',     'UniversitarioCompleto', 'Secretario',   8),
    (20000002, 'Carolina Inés',    'Duarte',    (CURRENT_DATE - INTERVAL '41 years 8 months 18 days')::date,  'Argentino', 'Soltero',    'UniversitarioCompleto', 'Secretaria',   1),
    (20000003, 'Federico',         'Almada',    (CURRENT_DATE - INTERVAL '38 years 4 months 11 days')::date,  'Argentino', 'Casado',     'UniversitarioCompleto', 'Secretario',  13),
    (20000004, 'Lucía Marina',     'Quiroga',   (CURRENT_DATE - INTERVAL '36 years 10 months 23 days')::date, 'Argentino', 'Casado',     'UniversitarioCompleto', 'Secretaria',  16),
    (20000005, 'Matías Ezequiel',  'Sandoval',  (CURRENT_DATE - INTERVAL '33 years 5 months 30 days')::date,  'Argentino', 'Soltero',    'UniversitarioCompleto', 'Secretario',  19),

    -- ---------------------------------------------------------------------
    -- Encargados de secretaria (30000001 - 30000005): el 3000000N, de la secretaria N
    -- ---------------------------------------------------------------------
    -- 30000001 cumple anios HOY (50); 30000002 cumple anios MANANA (46 hoy, 47 manana)
    (30000001, 'Norma Susana',     'Acosta',    (CURRENT_DATE - INTERVAL '50 years')::date,                   'Argentino', 'Viudo',      'SecundarioCompleto',    'Administrativa judicial', 7),
    (30000002, 'Julio César',      'Mansilla',  (CURRENT_DATE - INTERVAL '47 years' + INTERVAL '1 day')::date,'Argentino', 'Casado',     'TerciarioCompleto',     'Empleado judicial',       2),
    (30000003, 'Graciela Noemí',   'Rossi',     (CURRENT_DATE - INTERVAL '44 years 7 months 3 days')::date,   'Argentino', 'Divorciado', 'UniversitarioCompleto', 'Contadora',               12),
    (30000004, 'Osvaldo Luis',     'Techera',   (CURRENT_DATE - INTERVAL '39 years 2 months 16 days')::date,  'Argentino', 'Soltero',    'SecundarioCompleto',    'Administrativo',          15),
    (30000005, 'Valeria Soledad',  'Cabral',    (CURRENT_DATE - INTERVAL '35 years 11 months 8 days')::date,  'Argentino', 'Casado',     'UniversitarioCompleto', 'Abogada',                 18),

    -- ---------------------------------------------------------------------
    -- Encargados de fiscalia (31000001 - 31000005): el 3100000N, de la fiscalia N
    -- ---------------------------------------------------------------------
    (31000001, 'Alberto Ramón',    'Villalba',  (CURRENT_DATE - INTERVAL '56 years 4 months 10 days')::date,  'Argentino', 'Casado',     'UniversitarioCompleto', 'Fiscal', 11),
    (31000002, 'Mónica Beatriz',   'Ferreyra',  (CURRENT_DATE - INTERVAL '52 years 8 months 25 days')::date,  'Argentino', 'Divorciado', 'UniversitarioCompleto', 'Fiscal',  3),
    (31000003, 'Sergio Fabián',    'Núñez',     (CURRENT_DATE - INTERVAL '48 years 1 month 12 days')::date,   'Argentino', 'Casado',     'UniversitarioCompleto', 'Fiscal', 17),
    (31000004, 'Paula Andrea',     'Medina',    (CURRENT_DATE - INTERVAL '43 years 9 months 6 days')::date,   'Argentino', 'Soltero',    'UniversitarioCompleto', 'Fiscal', 21),
    (31000005, 'Diego Hernán',     'Peralta',   (CURRENT_DATE - INTERVAL '40 years 3 months 19 days')::date,  'Argentino', 'Casado',     'UniversitarioCompleto', 'Fiscal', NULL),

    -- ---------------------------------------------------------------------
    -- Familiares / duenios sin otro rol (40000001 - 40000004)
    --   40000001 y 40000002: madre y padre de 50000010 (conviven con el)
    --   40000003: hermana de 50000012
    --   40000004: hija de 50000014 (sin domicilio principal cargado)
    -- ---------------------------------------------------------------------
    (40000001, 'Elsa Rosa',        'Montiel',   (CURRENT_DATE - INTERVAL '66 years 5 months 12 days')::date,  'Argentino', 'Casado',     'PrimarioCompleto',      'Ama de casa', 5),
    (40000002, 'Raimundo Esteban', 'Cardozo',   (CURRENT_DATE - INTERVAL '69 years 1 month 3 days')::date,    'Argentino', 'Casado',     'PrimarioIncompleto',    'Jubilado',    5),
    (40000003, 'Verónica Beatriz', 'Píriz',     (CURRENT_DATE - INTERVAL '38 years 2 months 8 days')::date,   'Uruguayo',  'Soltero',    'TerciarioCompleto',     'Enfermera',  14),
    (40000004, 'Camila Abril',     'Barrios',   (CURRENT_DATE - INTERVAL '25 years 4 months 1 day')::date,    'Argentino', 'Soltero',    'SecundarioCompleto',    'Estudiante', NULL),

    -- ---------------------------------------------------------------------
    -- Acusados (50000001 - 50000022)
    -- ---------------------------------------------------------------------
    -- Consulta C: hermanos en una misma causa
    (50000001, 'Leandro Nicolás',  'Roldán',    (CURRENT_DATE - INTERVAL '31 years 2 months 7 days')::date,   'Argentino', 'Soltero',    'SecundarioIncompleto',  'Albañil',    4),
    (50000002, 'Ezequiel Mauricio','Roldán',    (CURRENT_DATE - INTERVAL '29 years 6 months 21 days')::date,  'Argentino', 'Soltero',    'SecundarioIncompleto',  'Changarín',  4),
    -- Consulta C: padre e hijo en una misma causa
    (50000003, 'Domingo Osvaldo',  'Ledesma',   (CURRENT_DATE - INTERVAL '59 years 1 month 15 days')::date,   'Argentino', 'Casado',     'PrimarioCompleto',      'Camionero',  6),
    (50000004, 'Cristian Damián',  'Ledesma',   (CURRENT_DATE - INTERVAL '33 years 8 months 4 days')::date,   'Argentino', 'Soltero',    'SecundarioCompleto',    'Chofer',     6),
    -- Consulta C: acusado emparentado con el juez 10000001 (viven en el mismo domicilio)
    (50000005, 'Joaquín',          'Fontana',   (CURRENT_DATE - INTERVAL '28 years 2 months 19 days')::date,  'Argentino', 'Soltero',    'UniversitarioIncompleto','Comerciante', 7),
    -- Consulta C: hermanos con el vinculo cargado en un solo sentido
    (50000006, 'Yamila Belén',     'Acuña',     (CURRENT_DATE - INTERVAL '35 years 7 months 2 days')::date,   'Argentino', 'Soltero',    'SecundarioCompleto',    'Empleada de comercio', 10),
    (50000007, 'Brian Maximiliano','Acuña',     (CURRENT_DATE - INTERVAL '38 years 11 months 11 days')::date, 'Argentino', 'Casado',     'PrimarioCompleto',      'Pintor',     10),
    -- Consulta C: hijo y madre, acusados en causas distintas (no deben aparecer)
    (50000008, 'Matías Gabriel',   'Quintana',  (CURRENT_DATE - INTERVAL '27 years 3 months 25 days')::date,  'Argentino', 'Soltero',    'SecundarioIncompleto',  'Repartidor', 23),
    (50000009, 'Rosa Elena',       'Quintana',  (CURRENT_DATE - INTERVAL '55 years 10 months 13 days')::date, 'Argentino', 'Viudo',      'PrimarioIncompleto',    'Empleada doméstica', 23),
    -- Consulta E: condenados en una causa y sobreseidos en otra
    (50000010, 'Walter Fabián',    'Cardozo',   (CURRENT_DATE - INTERVAL '44 years 4 months 22 days')::date,  'Argentino', 'Divorciado', 'PrimarioCompleto',      'Mecánico',   5),
    (50000011, 'Marcelo Javier',   'Benega',    (CURRENT_DATE - INTERVAL '36 years 9 months 9 days')::date,   'Paraguayo', 'Casado',     'SecundarioCompleto',    'Electricista', 9),
    (50000012, 'Gabriel Omar',     'Píriz',     (CURRENT_DATE - INTERVAL '41 years 1 month 28 days')::date,   'Uruguayo',  'Casado',     'SecundarioIncompleto',  'Pescador',   14),
    -- Consulta E: solo sobreseida
    (50000013, 'Karina Elizabeth', 'Lombardi',  (CURRENT_DATE - INTERVAL '30 years 5 months 16 days')::date,  'Argentino', 'Soltero',    'TerciarioIncompleto',   'Peluquera',  20),
    -- Consulta E: condenada en dos causas
    (50000014, 'Susana Mabel',     'Barrios',   (CURRENT_DATE - INTERVAL '52 years 3 months 8 days')::date,   'Argentino', 'Divorciado', 'PrimarioCompleto',      'Comerciante', 22),
    -- Resto de los acusados
    (50000015, 'Nelson Raúl',      'Silveira',  (CURRENT_DATE - INTERVAL '24 years 7 months 14 days')::date,  'Uruguayo',  'Soltero',    'SecundarioIncompleto',  'Peón rural', 9),
    (50000016, 'Fabio Henrique',   'Oliveira',  (CURRENT_DATE - INTERVAL '46 years 2 months 3 days')::date,   'Brasilero', 'Casado',     'PrimarioCompleto',      'Camionero',  24),
    (50000017, 'Anderson Luiz',    'Souza',     (CURRENT_DATE - INTERVAL '39 years 10 months 17 days')::date, 'Brasilero', 'Casado',     'SecundarioCompleto',    'Taxista',    24),
    (50000018, 'Hugo Alberto',     'Maidana',   (CURRENT_DATE - INTERVAL '61 years 5 months 5 days')::date,   'Argentino', 'Viudo',      'SinEscolarizar',        'Cuidacoches', 25),
    (50000019, 'Claudio Rubén',    'Gauto',     (CURRENT_DATE - INTERVAL '33 years 1 month 30 days')::date,   'Paraguayo', 'Soltero',    'PrimarioIncompleto',    'Pescador',   25),
    (50000020, 'Ramiro Esteban',   'Cabrera',   (CURRENT_DATE - INTERVAL '48 years 8 months 12 days')::date,  'Uruguayo',  'Casado',     'TerciarioCompleto',     'Contador',   20),
    (50000021, 'Patricio Iván',    'Mendoza',   (CURRENT_DATE - INTERVAL '26 years 4 months 23 days')::date,  'Boliviano', 'Soltero',    'SecundarioIncompleto',  'Albañil',    NULL),
    -- Sin domicilio principal: reservado para el condenado a Unidad de la prueba de sp_registrar_condena
    (50000022, 'Jorge Luis',       'Fuentes',   (CURRENT_DATE - INTERVAL '57 years 9 months 1 day')::date,    'Chileno',   'Casado',     'PrimarioCompleto',      'Comerciante', NULL);


-- =============================================================================
-- 3. FAMILIAR (18 filas)
-- Plan 9.2: cubre los 6 parentescos, con algunos vinculos cargados en un solo
--           sentido. Plan 9.4 (paso 3): fechas de nacimiento coherentes con
--           trg_validar_familiar (ya cargadas en persona).
--
-- Como se lee cada fila:
--   (dni_persona, dni_familiar, parentesco)  =  "dni_familiar es <parentesco>
--   de dni_persona". Ej.: (50000004, 50000003, 'Padre') = 50000003 es el
--   padre de 50000004.
--
-- Reparto de datos:
--   * Consulta C (v_causas_con_familiares): 4 vinculos son los que la
--     consulta debe encontrar:
--       - Roldan:           hermanos acusados            (ambos sentidos)
--       - Ledesma:          padre e hijo acusados        (ambos sentidos)
--       - Fontana:          acusado e hijo del juez 1    (ambos sentidos)
--       - Acuña:            hermanos acusados            (UN SOLO sentido)

--   * Al cargar causaJudicial y acusado (T41 y T42): los 4 vinculos de la
--     consulta C deben quedar dentro de la misma causa y los demas vinculos
--     entre acusados (Quintana) en causas distintas.
-- =============================================================================

INSERT INTO familiar
    (dni_persona, dni_familiar, parentesco)
VALUES
    -- ---------------------------------------------------------------------
    -- Consulta C: hermanos Roldan acusados, vinculo en los dos sentidos
    -- ---------------------------------------------------------------------
    (50000001, 50000002, 'Hermano'),
    (50000002, 50000001, 'Hermano'),

    -- ---------------------------------------------------------------------
    -- Consulta C: padre e hijo acusados, dos sentidos
    -- ---------------------------------------------------------------------
    (50000004, 50000003, 'Padre'),     -- Domingo Ledesma es padre de Cristian
    (50000003, 50000004, 'Hijo'),      -- Cristian Ledesma es hijo de Domingo

    -- ---------------------------------------------------------------------
    -- Consulta C: acusado emparentado con el juez 10000001, dos sentidos
    -- ---------------------------------------------------------------------
    (50000005, 10000001, 'Padre'),     -- el juez Ricardo Fontana es padre de Joaquin
    (10000001, 50000005, 'Hijo'),      -- Joaquin Fontana es hijo del juez

    -- ---------------------------------------------------------------------
    -- Consulta C: hermanos acusados con el vinculo cargado en UN SOLO sentido
    -- ---------------------------------------------------------------------
    (50000006, 50000007, 'Hermano'),   -- Brian Acuña es hermano de Yamila

    -- ---------------------------------------------------------------------
    -- Hijo y madre acusados en causas DISTINTAS: no deben aparecer en C
    -- ---------------------------------------------------------------------
    (50000008, 50000009, 'Madre'),     -- Rosa Quintana es madre de Matias
    (50000009, 50000008, 'Hijo'),      -- Matias Quintana es hijo de Rosa

    -- ---------------------------------------------------------------------
    -- Familia de Walter Cardozo (50000010), que convive con sus padres
    -- ---------------------------------------------------------------------
    (50000010, 40000001, 'Madre'),     -- Elsa Montiel es madre de Walter
    (50000010, 40000002, 'Padre'),     -- Raimundo Cardozo es padre de Walter
    (40000001, 50000010, 'Hijo'),      -- Walter es hijo de Elsa
    (40000002, 50000010, 'Hijo'),      -- Walter es hijo de Raimundo

    -- ---------------------------------------------------------------------
    -- Hermanos Pirez: Gabriel (acusado) y Veronica (no
    -- involucrada en ninguna causa)
    -- ---------------------------------------------------------------------
    (50000012, 40000003, 'Hermana'),   -- Veronica Piriz es hermana de Gabriel
    (40000003, 50000012, 'Hermano'),   -- Gabriel Piriz es hermano de Veronica

    -- ---------------------------------------------------------------------
    -- Madre e hija Barrios: Susana (acusada) y Camila (involucrada)
    -- ---------------------------------------------------------------------
    (50000014, 40000004, 'Hija'),      -- Camila Barrios es hija de Susana
    (40000004, 50000014, 'Madre'),     -- Susana Barrios es madre de Camila

    -- ---------------------------------------------------------------------
    -- Fiscales hermanos, en un solo sentido. Ninguno participa de
    -- una causa, asi que no afecta a la consulta C.
    -- ---------------------------------------------------------------------
    (31000004, 31000003, 'Hermano');   -- Sergio Nuñez es hermano de Paula Medina

-- =============================================================================
-- 4. DUENIODOMICILIO (33 filas)
-- Plan 9.2: 25 duenios actuales (fecha_fin nula) y 8 anteriores (con fecha_fin).
--
-- Reparto de datos:
--   * Domicilio 1: 2 duenios anteriores + 1 actual.
--   * Domicilios 2 al 7: 1 duenio anterior + 1 actual cada uno.
--   * Domicilios 8 al 25: solo 1 duenio actual cada uno.
--   * Cada periodo anterior cierra un dia antes del inicio del siguiente (asi
--     cumple trg_validar_duenio_domicilio sin problemas).
--   * Fechas relativas a la fecha de ejecucion. Todos los titulares
--     son mayores de edad (25 anios o mas) en la fecha_inicio de su periodo, y
--     cada duenio actual reside en ese domicilio (id_domicilio_principal).
-- =============================================================================

INSERT INTO duenioDomicilio
    (id_duenio_domicilio, fecha_inicio, fecha_fin, dni, id_domicilio)
VALUES
    -- ---------------------------------------------------------------------
    -- Domicilio 1: 2 duenios anteriores + 1 actual (filas 1 a 3)
    -- ---------------------------------------------------------------------
    ( 1, (CURRENT_DATE - INTERVAL '12 years')::date,          (CURRENT_DATE - INTERVAL '8 years')::date - 1,           40000001,  1),
    ( 2, (CURRENT_DATE - INTERVAL '8 years')::date,           (CURRENT_DATE - INTERVAL '4 years')::date - 1,           50000022,  1),
    ( 3, (CURRENT_DATE - INTERVAL '4 years')::date,           NULL,                                                    20000002,  1),

    -- ---------------------------------------------------------------------
    -- Domicilios 2 a 7: 1 duenio anterior + 1 actual c/u (filas 4 a 15)
    -- ---------------------------------------------------------------------
    ( 4, (CURRENT_DATE - INTERVAL '10 years')::date,          (CURRENT_DATE - INTERVAL '5 years')::date - 1,           30000002,  2),
    ( 5, (CURRENT_DATE - INTERVAL '5 years')::date,           NULL,                                                    10000004,  2),
    ( 6, (CURRENT_DATE - INTERVAL '9 years 6 months')::date,  (CURRENT_DATE - INTERVAL '4 years 6 months')::date - 1,  30000001,  3),
    ( 7, (CURRENT_DATE - INTERVAL '4 years 6 months')::date,  NULL,                                                    31000002,  3),
    ( 8, (CURRENT_DATE - INTERVAL '11 years')::date,          (CURRENT_DATE - INTERVAL '6 years')::date - 1,           30000003,  4),
    ( 9, (CURRENT_DATE - INTERVAL '6 years')::date,           NULL,                                                    50000001,  4),
    -- Domicilio 5: traspaso familiar de padre (40000002) a hijo (50000010)
    (10, (CURRENT_DATE - INTERVAL '8 years 6 months')::date,  (CURRENT_DATE - INTERVAL '3 years 6 months')::date - 1,  40000002,  5),
    (11, (CURRENT_DATE - INTERVAL '3 years 6 months')::date,  NULL,                                                    50000010,  5),
    (12, (CURRENT_DATE - INTERVAL '7 years')::date,           (CURRENT_DATE - INTERVAL '2 years 6 months')::date - 1,  31000005,  6),
    (13, (CURRENT_DATE - INTERVAL '2 years 6 months')::date,  NULL,                                                    50000003,  6),
    (14, (CURRENT_DATE - INTERVAL '10 years 6 months')::date, (CURRENT_DATE - INTERVAL '5 years 6 months')::date - 1,  30000004,  7),
    (15, (CURRENT_DATE - INTERVAL '5 years 6 months')::date,  NULL,                                                    10000001,  7),

    -- ---------------------------------------------------------------------
    -- Domicilios 8 a 25: solo duenio actual (filas 16 a 33)
    -- ---------------------------------------------------------------------
    (16, (CURRENT_DATE - INTERVAL '9 years')::date,           NULL, 20000001,  8),
    (17, (CURRENT_DATE - INTERVAL '8 years 3 months')::date,  NULL, 50000011,  9),
    (18, (CURRENT_DATE - INTERVAL '7 years 6 months')::date,  NULL, 50000007, 10),
    (19, (CURRENT_DATE - INTERVAL '6 years 9 months')::date,  NULL, 31000001, 11),
    (20, (CURRENT_DATE - INTERVAL '6 years')::date,           NULL, 10000002, 12),
    (21, (CURRENT_DATE - INTERVAL '5 years 8 months')::date,  NULL, 20000003, 13),
    (22, (CURRENT_DATE - INTERVAL '5 years 2 months')::date,  NULL, 50000012, 14),
    (23, (CURRENT_DATE - INTERVAL '4 years 9 months')::date,  NULL, 10000003, 15),
    (24, (CURRENT_DATE - INTERVAL '4 years 3 months')::date,  NULL, 20000004, 16),
    (25, (CURRENT_DATE - INTERVAL '3 years 10 months')::date, NULL, 31000003, 17),
    (26, (CURRENT_DATE - INTERVAL '3 years 4 months')::date,  NULL, 10000005, 18),
    (27, (CURRENT_DATE - INTERVAL '2 years 11 months')::date, NULL, 20000005, 19),
    (28, (CURRENT_DATE - INTERVAL '2 years 5 months')::date,  NULL, 50000020, 20),
    (29, (CURRENT_DATE - INTERVAL '2 years')::date,           NULL, 31000004, 21),
    (30, (CURRENT_DATE - INTERVAL '1 year 8 months')::date,   NULL, 50000014, 22),
    (31, (CURRENT_DATE - INTERVAL '1 year 4 months')::date,   NULL, 50000009, 23),
    (32, (CURRENT_DATE - INTERVAL '1 year')::date,            NULL, 50000016, 24),
    (33, (CURRENT_DATE - INTERVAL '8 months')::date,          NULL, 50000018, 25);

-- =============================================================================
-- 5. JUEZ (5 filas)
-- Plan 9.2, 9.3 y 9.4 (paso 5): 5 jueces ya cargados en persona.
-- =============================================================================

INSERT INTO juez
    (dni)
VALUES
    (10000001), -- Ricardo Daniel Fontana
    (10000002), -- Marta Beatriz Olivera
    (10000003), -- Héctor Raúl Benítez
    (10000004), -- Silvia Graciela Paredes
    (10000005); -- Gustavo Adolfo Lencina
    
-- =============================================================================
-- 6. SECRETARIA (5 filas).
-- Plan 9.2 y 9.3: 5 secretarias judiciales, cada una con su domicilio
--                 institucional (26 al 30) y su encargado (30000001 al 30000005).
-- =============================================================================

INSERT INTO secretaria
    (id_secretaria, nombre, id_domicilio, dni_encargado)
VALUES
    -- ---------------------------------------------------------------------
    -- Secretarias con causas asignadas en el paso 10 (causaJudicial)
    -- ---------------------------------------------------------------------
    (1, 'Secretaría Penal 1',            26, 30000001), -- Parana
    (2, 'Secretaría Penal 2',            27, 30000002), -- Concepcion del Uruguay
    (3, 'Secretaría Correccional 1',     28, 30000003), -- Gualeguaychu
    (4, 'Secretaría de Ejecución Penal', 29, 30000004), -- Concordia
    -- ---------------------------------------------------------------------
    -- Secretaria sin causas (se usa para probar 0 filas en consulta A)
    -- ---------------------------------------------------------------------
    (5, 'Secretaría de Garantías',       30, 30000005); -- Colon

-- =============================================================================
-- 7. SECRETARIO (5 filas)
-- Plan 9.2, 9.3 y 9.4 (paso 7): 5 secretarios ya cargados en persona,
-- asignados cada uno a su secretaria (1 a 5).
-- =============================================================================

INSERT INTO secretario
    (dni, id_secretaria)
VALUES
    (20000001, 1), -- Pablo Andrés Giménez -> Secretaría Penal 1
    (20000002, 2), -- Carolina Inés Duarte -> Secretaría Penal 2
    (20000003, 3), -- Federico Almada -> Secretaría Correccional 1
    (20000004, 4), -- Lucía Marina Quiroga -> Secretaría de Ejecución Penal
    (20000005, 5); -- Matías Ezequiel Sandoval -> Secretaría de Garantías
    
-- =============================================================================
-- 8. FISCALIA (5 filas)
-- Plan 9.2 y 9.3: 5 fiscalias, cada una con su domicilio institucional (31 al 35)
--                 y su encargado (31000001 al 31000005).
-- =============================================================================

INSERT INTO fiscalia
    (id_fiscalia, nombre, id_domicilio, dni_encargado)
VALUES
    (1, 'Fiscalía Penal 1 - Paraná',                 31, 31000001),
    (2, 'Fiscalía Penal 2 - Concepción del Uruguay', 32, 31000002),
    (3, 'Fiscalía Correccional - Concordia',         33, 31000003),
    (4, 'Fiscalía de Investigación - Gualeguay',     34, 31000004),
    (5, 'Fiscalía de Instrucción - Villaguay',       35, 31000005);

-- =============================================================================
-- 9. UNIDADCARCELARIA (5 filas)
-- Plan 9.2 y 9.3: 5 unidades carcelarias, cada una con su domicilio
--                 institucional unico (36 al 40, restriccion uq_unidad_domicilio).
-- Su nombre es su localidad para simplificarlo.
-- =============================================================================

INSERT INTO unidadCarcelaria
    (id_unidad, nombre, id_domicilio)
VALUES
    (1, 'Unidad Penal N° 1 - Concepción del Uruguay', 36),
    (2, 'Unidad Penal N° 2 - Paraná',                 37),
    (3, 'Unidad Penal N° 3 - Gualeguaychú',           38),
    (4, 'Unidad Penal N° 4 - Concordia',              39),
    (5, 'Unidad Penal N° 5 - Victoria',               40);

-- ==================================================================================
-- 10. CAUSAJUDICIAL (15 filas)
-- Esta tabla es muy importante, tener en cuenta la información que se declara abajo.
-- Plan 9.2: 15 causas judiciales (todas nacen con fecha_resolucion nula; el
--           trigger trg_cerrar_resolucion la completa en el paso 12 al resolver
--           a todos los acusados de cada causa).
-- Plan 9.4 (paso 10), 9.5 y 9.6:
--   * El secretario designado pertenece siempre a la secretaria de la causa
--     (2000000N -> secretaria N).
--   * Secretaria 5 (Colon) queda sin causas (consulta A devuelve 0 filas).
--   * Secretaria 1: 5 causas dentro de los ultimos 6 meses (consulta A) y 2
--     mas viejas, una justo fuera del limite de 6 meses (causa 6) y otra para
--     las condenas con modificaciones de la consulta B (causa 7).
--   * Causa 3 lleva al juez 10000001 (Fontana) para el vinculo con su hijo
--     acusado en la consulta C.
--   * Fechas relativas a la fecha de ejecucion (plan 9.7).
-- ==================================================================================

INSERT INTO causaJudicial
    (numero_registro, caratula, fecha_alta, fecha_resolucion,
     dni_juez, dni_secretario, id_fiscalia, id_secretaria)
VALUES
    -- ---------------------------------------------------------------------
    -- Secretaria 1 (Parana): 5 causas en ultimos 6 meses + 2 mas viejas
    -- ---------------------------------------------------------------------
    ( 1, 'Roldán, Leandro Nicolás y otro s/ Robo agravado',       (CURRENT_DATE - INTERVAL '5 months')::date,          NULL, 10000002, 20000001, 1, 1),
    ( 2, 'Lombardi, Karina Elizabeth s/ Estafa',                  (CURRENT_DATE - INTERVAL '4 months')::date,          NULL, 10000003, 20000001, 1, 1),
    ( 3, 'Fontana, Joaquín s/ Lesiones culposas',                 (CURRENT_DATE - INTERVAL '3 months')::date,          NULL, 10000001, 20000001, 1, 1),
    ( 4, 'Silveira, Nelson Raúl s/ Hurto calificado',             (CURRENT_DATE - INTERVAL '2 months')::date,          NULL, 10000004, 20000001, 2, 1),
    ( 5, 'Mendoza, Patricio Iván s/ Daño agravado',               (CURRENT_DATE - INTERVAL '1 month')::date,           NULL, 10000005, 20000001, 1, 1),
    -- Causas anteriores a los ultimos 6 meses (causa 6: justo fuera del limite)
    ( 6, 'Acuña, Yamila Belén y otro s/ Encubrimiento',           (CURRENT_DATE - INTERVAL '6 months')::date - 1,      NULL, 10000002, 20000001, 1, 1),
    ( 7, 'Cardozo, Walter Fabián y otros s/ Asociación ilícita',  (CURRENT_DATE - INTERVAL '3 years 6 months')::date,  NULL, 10000003, 20000001, 2, 1),

    -- ---------------------------------------------------------------------
    -- Secretaria 2 (Concepcion del Uruguay): 4 causas
    -- ---------------------------------------------------------------------
    ( 8, 'Píriz, Gabriel Omar s/ Contrabando agravado',           (CURRENT_DATE - INTERVAL '4 years')::date,           NULL, 10000004, 20000002, 2, 2),
    ( 9, 'Ledesma, Domingo Osvaldo y otro s/ Robo en poblado',    (CURRENT_DATE - INTERVAL '3 years')::date,           NULL, 10000001, 20000002, 2, 2),
    (10, 'Barrios, Susana Mabel y otro s/ Administración infiel', (CURRENT_DATE - INTERVAL '2 years 6 months')::date,  NULL, 10000005, 20000002, 3, 2),
    (11, 'Quintana, Matías Gabriel y otro s/ Hurto simple',       (CURRENT_DATE - INTERVAL '3 months 15 days')::date,  NULL, 10000002, 20000002, 2, 2),

    -- ---------------------------------------------------------------------
    -- Secretaria 3 (Gualeguaychu): 2 causas
    -- ---------------------------------------------------------------------
    (12, 'Quintana, Rosa Elena y otros s/ Defraudación',          (CURRENT_DATE - INTERVAL '2 years')::date,           NULL, 10000003, 20000003, 3, 3),
    (13, 'Barrios, Susana Mabel y otro s/ Falsificación',         (CURRENT_DATE - INTERVAL '1 year 6 months')::date,   NULL, 10000004, 20000003, 4, 3),

    -- ---------------------------------------------------------------------
    -- Secretaria 4 (Concordia): 2 causas
    -- (Secretaria 5 queda sin causas para la consulta A)
    -- ---------------------------------------------------------------------
    (14, 'Maidana, Hugo Alberto y otro s/ Portación de arma',     (CURRENT_DATE - INTERVAL '1 year')::date,            NULL, 10000005, 20000004, 4, 4),
    (15, 'Gauto, Claudio Rubén s/ Amenazas calificadas',          (CURRENT_DATE - INTERVAL '4 months 15 days')::date,  NULL, 10000001, 20000004, 5, 4);
	
-- =============================================================================
-- 11. ACUSADO (26 filas)
-- Plan 9.2: 26 acusados correspondientes a 22 personas (50000001 a 50000022),
--           con 4 personas acusadas en dos causas (50000010, 50000011,
--           50000012 y 50000014).
-- Plan 9.4 (paso 11) y 9.6:
--   * Se cargan todos los acusados de las 15 causas antes de registrar estados
--     de resolucion en el paso 12 (no se admiten altas en causas resueltas).
--   * fecha_resolucion va en NULL: la completa trg_cerrar_resolucion en paso 12.
--   * El estado inicial 'Indagado' NO se inserta a mano: trg_validar_acusado_alta
--     genera automaticamente las 26 filas iniciales (id_estado_acusado 1 a 26)
--     en historialEstadoAcusado con la fecha_alta de cada causa.
-- =============================================================================

INSERT INTO acusado
    (id_acusado, fecha_resolucion, dni, numero_registro)
VALUES
    -- ---------------------------------------------------------------------
    -- Secretaria 1 - Causas dentro de los ultimos 6 meses (causas 1 a 5: 6 filas)
    -- ---------------------------------------------------------------------
    ( 1, NULL, 50000001,  1), 
    ( 2, NULL, 50000002,  1),
    ( 3, NULL, 50000013,  2), 
    ( 4, NULL, 50000005,  3),
    ( 5, NULL, 50000015,  4),
    ( 6, NULL, 50000021,  5),

    -- ---------------------------------------------------------------------
    -- Secretaria 1 - Causas anteriores a los 6 meses (causas 6 y 7)
    -- ---------------------------------------------------------------------
    ( 7, NULL, 50000006,  6),
    ( 8, NULL, 50000007,  6),
    ( 9, NULL, 50000010,  7),
    (10, NULL, 50000011,  7),
    (11, NULL, 50000020,  7),

    -- ---------------------------------------------------------------------
    -- Secretaria 2 (causas 8 a 11)
    -- ---------------------------------------------------------------------
    (12, NULL, 50000012,  8),
    (13, NULL, 50000003,  9),
    (14, NULL, 50000004,  9),
    (15, NULL, 50000014, 10),
    (16, NULL, 50000010, 10),
    (17, NULL, 50000008, 11),
    (18, NULL, 50000011, 11),

    -- ---------------------------------------------------------------------
    -- Secretaria 3 (causas 12 y 13)
    -- ---------------------------------------------------------------------
    (19, NULL, 50000009, 12),
    (20, NULL, 50000016, 12),
    (21, NULL, 50000012, 12),
    (22, NULL, 50000014, 13),
    (23, NULL, 50000017, 13),

    -- ---------------------------------------------------------------------
    -- Secretaria 4 (causas 14 y 15)
    -- ---------------------------------------------------------------------
    (24, NULL, 50000018, 14),
    (25, NULL, 50000022, 14),
    (26, NULL, 50000019, 15);

-- =============================================================================
-- 12. HISTORIALESTADOACUSADO (68 filas: 26 por trigger + 42 manuales)
-- Plan 9.2: 68 registros en total (26 Indagado generados automaticamente por
--           el trigger en el paso 11, mas 23 Procesado, 15 Condenado y
--           4 Sobreseido cargados aqui).
-- Plan 9.4 (paso 12), 9.5 y 9.6:
--   * Los registros 1 a 26 corresponden al estado inicial 'Indagado' creado por
--     trg_validar_acusado_alta, por lo que esta carga arranca en el id 27.
--   * Cada acusado avanza en orden cronologico: Indagado -> Procesado ->
--     Condenado o Sobreseido (ninguno pasa de Condenado a Sobreseido).
--   * Los acusados 4, 6 y 26 quedan en Indagado y no llevan filas aqui.
--   * Al insertar Condenado o Sobreseido, trg_cerrar_resolucion completa las
--     fechas de resolucion del acusado y de las causas totalmente resueltas.
-- =============================================================================

INSERT INTO historialEstadoAcusado
    (id_estado_acusado, estado, fecha_cambio, id_acusado)
VALUES
    -- ---------------------------------------------------------------------
    -- Secretaria 1: causas de los ultimos 6 meses (causas 1 a 5)
    -- (Los acusados 4 y 6 permanecen en Indagado)
    -- ---------------------------------------------------------------------
    -- Causa 1: acusado 1 condenado, acusado 2 procesado (causa abierta)
    (27, 'Procesado',  (CURRENT_DATE - INTERVAL '4 months')::date,          1),
    (28, 'Condenado',  (CURRENT_DATE - INTERVAL '3 months')::date,          1),
    (29, 'Procesado',  (CURRENT_DATE - INTERVAL '3 months 15 days')::date,  2),
    -- Causa 2: acusado 3 sobreseido (causa resuelta)
    (30, 'Procesado',  (CURRENT_DATE - INTERVAL '3 months')::date,          3),
    (31, 'Sobreseido', (CURRENT_DATE - INTERVAL '2 months')::date,          3),
    -- Causa 4: acusado 5 procesado (causa abierta)
    (32, 'Procesado',  (CURRENT_DATE - INTERVAL '1 month')::date,           5),

    -- ---------------------------------------------------------------------
    -- Secretaria 1: causas anteriores a los 6 meses (causas 6 y 7)
    -- ---------------------------------------------------------------------
    -- Causa 6: acusado 7 condenado, acusado 8 procesado (causa abierta)
    (33, 'Procesado',  (CURRENT_DATE - INTERVAL '5 months')::date,          7),
    (34, 'Condenado',  (CURRENT_DATE - INTERVAL '3 months 15 days')::date,  7),
    (35, 'Procesado',  (CURRENT_DATE - INTERVAL '4 months 15 days')::date,  8),
    -- Causa 7: acusados 9, 10 y 11 condenados (causa resuelta)
    (36, 'Procesado',  (CURRENT_DATE - INTERVAL '3 years 4 months')::date,  9),
    (37, 'Condenado',  (CURRENT_DATE - INTERVAL '3 years 2 months')::date,  9),
    (38, 'Procesado',  (CURRENT_DATE - INTERVAL '3 years 4 months')::date, 10),
    (39, 'Condenado',  (CURRENT_DATE - INTERVAL '3 years 1 month')::date,  10),
    (40, 'Procesado',  (CURRENT_DATE - INTERVAL '3 years 3 months')::date, 11),
    (41, 'Condenado',  (CURRENT_DATE - INTERVAL '3 years 1 month')::date,  11),

    -- ---------------------------------------------------------------------
    -- Secretaria 2 (causas 8 a 11)
    -- ---------------------------------------------------------------------
    -- Causa 8: acusado 12 condenado (causa resuelta)
    (42, 'Procesado',  (CURRENT_DATE - INTERVAL '3 years 9 months')::date, 12),
    (43, 'Condenado',  (CURRENT_DATE - INTERVAL '3 years 6 months')::date, 12),
    -- Causa 9: acusados 13 y 14 condenados (causa resuelta)
    (44, 'Procesado',  (CURRENT_DATE - INTERVAL '2 years 10 months')::date, 13),
    (45, 'Condenado',  (CURRENT_DATE - INTERVAL '2 years 8 months')::date,  13),
    (46, 'Procesado',  (CURRENT_DATE - INTERVAL '2 years 9 months')::date,  14),
    (47, 'Condenado',  (CURRENT_DATE - INTERVAL '2 years 6 months')::date,  14),
    -- Causa 10: acusado 15 condenado, acusado 16 sobreseido (causa resuelta)
    (48, 'Procesado',  (CURRENT_DATE - INTERVAL '2 years 4 months')::date,  15),
    (49, 'Condenado',  (CURRENT_DATE - INTERVAL '2 years 2 months')::date,  15),
    (50, 'Procesado',  (CURRENT_DATE - INTERVAL '2 years 4 months')::date,  16),
    (51, 'Sobreseido', (CURRENT_DATE - INTERVAL '2 years 1 month')::date,   16),
    -- Causa 11: acusado 17 procesado, acusado 18 sobreseido (causa abierta)
    (52, 'Procesado',  (CURRENT_DATE - INTERVAL '2 months')::date,          17),
    (53, 'Procesado',  (CURRENT_DATE - INTERVAL '2 months 15 days')::date,  18),
    (54, 'Sobreseido', (CURRENT_DATE - INTERVAL '1 month 15 days')::date,   18),

    -- ---------------------------------------------------------------------
    -- Secretaria 3 (causas 12 y 13)
    -- ---------------------------------------------------------------------
    -- Causa 12: acusados 19 y 20 condenados, acusado 21 sobreseido (causa resuelta)
    (55, 'Procesado',  (CURRENT_DATE - INTERVAL '1 year 10 months')::date,  19),
    (56, 'Condenado',  (CURRENT_DATE - INTERVAL '1 year 8 months')::date,   19),
    (57, 'Procesado',  (CURRENT_DATE - INTERVAL '1 year 10 months')::date,  20),
    (58, 'Condenado',  (CURRENT_DATE - INTERVAL '1 year 7 months')::date,   20),
    (59, 'Procesado',  (CURRENT_DATE - INTERVAL '1 year 9 months')::date,   21),
    (60, 'Sobreseido', (CURRENT_DATE - INTERVAL '1 year 6 months')::date,   21),
    -- Causa 13: acusados 22 y 23 condenados (causa resuelta)
    (61, 'Procesado',  (CURRENT_DATE - INTERVAL '1 year 4 months')::date,   22),
    (62, 'Condenado',  (CURRENT_DATE - INTERVAL '1 year 2 months')::date,   22),
    (63, 'Procesado',  (CURRENT_DATE - INTERVAL '1 year 4 months')::date,   23),
    (64, 'Condenado',  (CURRENT_DATE - INTERVAL '1 year 2 months')::date,   23),

    -- ---------------------------------------------------------------------
    -- Secretaria 4 (causas 14 y 15)
    -- (El acusado 26 de la causa 15 permanece en Indagado)
    -- ---------------------------------------------------------------------
    -- Causa 14: acusados 24 y 25 condenados (causa resuelta)
    (65, 'Procesado',  (CURRENT_DATE - INTERVAL '9 months')::date,          24),
    (66, 'Condenado',  (CURRENT_DATE - INTERVAL '6 months')::date,          24),
    (67, 'Procesado',  (CURRENT_DATE - INTERVAL '9 months')::date,          25),
    (68, 'Condenado',  (CURRENT_DATE - INTERVAL '6 months')::date,          25);

-- =============================================================================
-- 13. CONDENA (15 filas)
-- Plan 9.2: 15 condenas, una por cada acusado condenado (9 de modalidad Unidad
--           y 6 de modalidad Domiciliaria).
-- Plan 9.4 (paso 13), 9.5 y 9.6:
--   * Todas las fechas de inicio son posteriores a la fecha en que el acusado
--     paso a estado Condenado en el paso 12 (trg_validar_alta_condena).
--   * fecha_fin se calcula exactamente como fecha_inicio + duracion_meses meses
--     para cumplir la restriccion ck_condena_fecha_fin en cualquier fecha.
--   * Las condenas domiciliarias utilizan el domicilio principal cargado en
--     persona para cada condenado; las de unidad utilizan las unidades 1 a 5.
--   * Todas nacen sin baja (fecha_baja y motivo_baja en NULL) porque el trigger
--     trg_validar_alta_condena exige que una condena nueva nazca activa.
--   * La baja de la condena 12 (domiciliaria con baja de la consulta D) se
--     registra mediante UPDATE al final de este bloque. La baja de la condena 7
--     (unidad con 4 traslados y baja de la consulta F) se aplicara al final del
--     paso 14, luego de cargar sus traslados.
-- =============================================================================

INSERT INTO condena
    (id_condena, modalidad, duracion_meses, fecha_inicio, fecha_fin,
     fecha_baja, motivo_baja, id_acusado, id_unidad, id_domicilio)
VALUES
    -- ---------------------------------------------------------------------
    -- Secretaria 1 (causas 1, 6 y 7)
    -- ---------------------------------------------------------------------
    -- Condena 1: domiciliaria vigente (acusado 1, domicilio 4).
    ( 1, 'Domiciliaria', 24,
      (CURRENT_DATE - INTERVAL '2 months')::date,
      ((CURRENT_DATE - INTERVAL '2 months')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL,  1, NULL,  4),

    -- Condena 2: unidad sin modificaciones (acusado 7, unidad 1).
    ( 2, 'Unidad', 36,
      (CURRENT_DATE - INTERVAL '3 months')::date,
      ((CURRENT_DATE - INTERVAL '3 months')::date + 36 * INTERVAL '1 month')::date,
      NULL, NULL,  7,    1, NULL),

    -- Condena 3: unidad en secretaria 1 (tendra 6 extensiones/reducciones).
    ( 3, 'Unidad', 48,
      (CURRENT_DATE - INTERVAL '3 years')::date,
      ((CURRENT_DATE - INTERVAL '3 years')::date + 48 * INTERVAL '1 month')::date,
      NULL, NULL,  9,    1, NULL),

    -- Condena 4: unidad vencida en secretaria 1
    -- (tendra 4 extensiones/reducciones y 3 traslados a unidad).
    ( 4, 'Unidad', 24,
      (CURRENT_DATE - INTERVAL '3 years')::date,
      ((CURRENT_DATE - INTERVAL '3 years')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL, 10,    2, NULL),

    -- Condena 5: unidad en secretaria 1 (tendra 5 extensiones/reducciones).
    ( 5, 'Unidad', 36,
      (CURRENT_DATE - INTERVAL '2 years 10 months')::date,
      ((CURRENT_DATE - INTERVAL '2 years 10 months')::date + 36 * INTERVAL '1 month')::date,
      NULL, NULL, 11,    3, NULL),

    -- ---------------------------------------------------------------------
    -- Secretaria 2 (causas 8, 9 y 10)
    -- ---------------------------------------------------------------------
    -- Condena 6: unidad vencida sin baja en secretaria 2
    -- (tendra 5 extensiones/reducciones y 4 traslados a unidad).
    ( 6, 'Unidad', 24,
      (CURRENT_DATE - INTERVAL '3 years 4 months')::date,
      ((CURRENT_DATE - INTERVAL '3 years 4 months')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL, 12,    1, NULL),

    -- Condena 7: unidad vencida con baja
    -- (tendra 4 traslados a unidad en el paso 14 y luego se dara de baja).
    ( 7, 'Unidad', 24,
      (CURRENT_DATE - INTERVAL '2 years 6 months')::date,
      ((CURRENT_DATE - INTERVAL '2 years 6 months')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL, 13,    2, NULL),

    -- Condena 8: domiciliaria vigente (acusado 14, domicilio 6)
    ( 8, 'Domiciliaria', 48,
      (CURRENT_DATE - INTERVAL '2 years 4 months')::date,
      ((CURRENT_DATE - INTERVAL '2 years 4 months')::date + 48 * INTERVAL '1 month')::date,
      NULL, NULL, 14, NULL,  6),

    -- Condena 9 (tendra 4 traslados y 1 extension que lleva la fecha de fin vigente al futuro
	-- para que todavia no venza)
    ( 9, 'Unidad', 20,
      (CURRENT_DATE - INTERVAL '2 years')::date,
      ((CURRENT_DATE - INTERVAL '2 years')::date + 20 * INTERVAL '1 month')::date,
      NULL, NULL, 15,    3, NULL),

    -- ---------------------------------------------------------------------
    -- Secretaria 3 (causas 12 y 13)
    -- ---------------------------------------------------------------------
    -- Condena 10: unidad que sera trasladada a domicilio
    -- (Funciona para comprobar v_condena_vigente).
    (10, 'Unidad', 36,
      (CURRENT_DATE - INTERVAL '1 year 6 months')::date,
      ((CURRENT_DATE - INTERVAL '1 year 6 months')::date + 36 * INTERVAL '1 month')::date,
      NULL, NULL, 19,    4, NULL),

    -- Condena 11: domiciliaria que sera trasladada a unidad
    (11, 'Domiciliaria', 36,
      (CURRENT_DATE - INTERVAL '1 year 5 months')::date,
      ((CURRENT_DATE - INTERVAL '1 year 5 months')::date + 36 * INTERVAL '1 month')::date,
      NULL, NULL, 20, NULL, 24),

    -- Condena 12: domiciliaria con baja (acusado 22, domicilio 22)
    (12, 'Domiciliaria', 24,
      (CURRENT_DATE - INTERVAL '1 year')::date,
      ((CURRENT_DATE - INTERVAL '1 year')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL, 22, NULL, 22),

    -- Condena 13: domiciliaria vencida sin baja (acusado 23, domicilio 24)
    (13, 'Domiciliaria', 12,
      (CURRENT_DATE - INTERVAL '1 year 1 month')::date,
      ((CURRENT_DATE - INTERVAL '1 year 1 month')::date + 12 * INTERVAL '1 month')::date,
      NULL, NULL, 23, NULL, 24),

    -- ---------------------------------------------------------------------
    -- Secretaria 4 (causa 14)
    -- ---------------------------------------------------------------------
    -- Condena 14: domiciliaria que todavia no empezo (acusado 24, domicilio 25)
    (14, 'Domiciliaria', 18,
      (CURRENT_DATE + INTERVAL '1 month')::date,
      ((CURRENT_DATE + INTERVAL '1 month')::date + 18 * INTERVAL '1 month')::date,
      NULL, NULL, 24, NULL, 25),

    -- Condena 15: unidad sin modificaciones (acusado 25, persona sin domicilio principal)
    (15, 'Unidad', 24,
      (CURRENT_DATE - INTERVAL '5 months')::date,
      ((CURRENT_DATE - INTERVAL '5 months')::date + 24 * INTERVAL '1 month')::date,
      NULL, NULL, 25,    5, NULL);

-- Baja de la condena 12 (domiciliaria con baja; no tiene modificaciones)
UPDATE condena
   SET fecha_baja  = (CURRENT_DATE - INTERVAL '3 months')::date,
       motivo_baja = 'Libertad condicional otorgada por resolucion judicial'
 WHERE id_condena  = 12;

-- =============================================================================
-- 14. MODIFICACIONCONDENA (38 filas: 21 extensiones o reducciones + 17 traslados)
-- Plan 9.2: 38 modificaciones. Plan 9.4 (paso 14): en orden cronologico dentro
--           de cada condena. Plan 9.5: datos disenados para las consultas B, D y F.
--
-- Reglas que respeta cada fila (trg_validar_modificacion_condena y CHECK):
--   * Extension : duracion_nueva_meses MAYOR que la duracion vigente.
--     Reduccion : duracion_nueva_meses MENOR que la duracion vigente.
--     Traslado  : duracion_nueva_meses IGUAL a la duracion vigente (no la altera).
--   * Extension / Reduccion llevan id_unidad e id_domicilio nulos (ck_modif_destino).
--   * Traslado lleva exactamente un destino, distinto del destino vigente. Si es
--     un domicilio, es el principal de la persona condenada.
--   * La fecha no es anterior al inicio de la condena ni a su ultima modificacion.
--   * La condena no tiene baja al momento de cada modificacion. La baja de la
--     condena 7 se registra DESPUES, al final de este bloque.
--
-- Reparto por condena (ext/red + traslados):
--   Condena  3: 6 + 0   (secretaria 1; consulta B: 6 modificaciones)
--   Condena  4: 4 + 3   (secretaria 1; consulta B: 4 (queda afuera); consulta F: 3 traslados (queda afuera))
--   Condena  5: 5 + 0   (secretaria 1; consulta B: 5 (justo en el limite))
--   Condena  6: 5 + 4   (secretaria 2; consulta B: 5; consulta F: vencida sin baja)
--   Condena  7: 0 + 4   (secretaria 2; consulta F: vencida con baja)
--   Condena  9: 1 + 4   (secretaria 2; consulta F: la extension la lleva al futuro, no vencida)
--   Condena 10: 0 + 1   (consulta D: de Unidad a domicilio)
--   Condena 11: 0 + 1   (consulta D: de domicilio a Unidad)
--   Total     : 21 + 17 = 38
-- Las condenas 1, 2, 8, 12, 13, 14 y 15 no tienen modificaciones.
-- =============================================================================

INSERT INTO modificacionCondena
    (id_modificacion, tipo, fecha, razon, duracion_nueva_meses,
     id_condena, id_unidad, id_domicilio)
VALUES
    -- ---------------------------------------------------------------------
    -- Condena 3 (unidad 1, 48 meses desde hace 3 anios): 6 extensiones/reducciones
    -- Duracion vigente: 48 -> 54 -> 60 -> 54 -> 58 -> 52 -> 50
    -- ---------------------------------------------------------------------
    ( 1, 'Extension', (CURRENT_DATE - INTERVAL '2 years 6 months')::date, 'Extension por reincidencia en faltas disciplinarias graves', 54, 3, NULL, NULL),
    ( 2, 'Extension', (CURRENT_DATE - INTERVAL '2 years')::date,'Extension por intento de fuga frustrado', 60, 3, NULL, NULL),
    ( 3, 'Reduccion', (CURRENT_DATE - INTERVAL '1 year 6 months')::date, 'Reduccion por conducta ejemplar y participacion en talleres',54, 3, NULL, NULL),
    ( 4, 'Extension', (CURRENT_DATE - INTERVAL '1 year')::date, 'Extension por agresion a otro interno', 58, 3, NULL, NULL),
    ( 5, 'Reduccion', (CURRENT_DATE - INTERVAL '6 months')::date, 'Reduccion por conducta ejemplar y finalizacion de estudios secundarios', 52, 3, NULL, NULL),
    ( 6, 'Reduccion', (CURRENT_DATE - INTERVAL '2 months')::date, 'Reduccion por resolucion favorable del tribunal de ejecucion', 50, 3, NULL, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 4 (unidad 2, 24 meses desde hace 3 anios): 4 ext/red + 3 traslados
    -- Duracion vigente: 24 -> 30 -> 28 -> 33 -> 30 (fin vigente: hace 6 meses, vencida)
    -- Destino vigente: unidad 2 -> 3 -> 4 -> 5
    -- ---------------------------------------------------------------------
    ( 7, 'Extension', (CURRENT_DATE - INTERVAL '2 years 9 months')::date, 'Extension por sanciones disciplinarias reiteradas', 30, 4, NULL, NULL),
    ( 8, 'Traslado',  (CURRENT_DATE - INTERVAL '2 years 6 months')::date, 'Traslado por problemas de convivencia con otros internos', 30, 4, 3, NULL),
    ( 9, 'Reduccion', (CURRENT_DATE - INTERVAL '2 years')::date, 'Reduccion por buen comportamiento sostenido', 28, 4, NULL, NULL),
    (10, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 9 months')::date, 'Traslado por sobrepoblacion de la unidad de origen', 28, 4, 4, NULL),
    (11, 'Extension', (CURRENT_DATE - INTERVAL '1 year 3 months')::date, 'Extension por falta grave cometida durante el traslado', 33, 4, NULL, NULL),
    (12, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year')::date, 'Traslado por razones de seguridad ordenado por el juzgado', 33, 4, 5, NULL),
    (13, 'Reduccion', (CURRENT_DATE - INTERVAL '9 months')::date, 'Reduccion por cumplimiento del programa de reinsercion laboral', 30, 4, NULL, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 5 (unidad 3, 36 meses desde hace 2 anios y 10 meses): 5 ext/red
    -- Duracion vigente: 36 -> 40 -> 44 -> 40 -> 42 -> 38
    -- ---------------------------------------------------------------------
    (14, 'Extension', (CURRENT_DATE - INTERVAL '2 years 6 months')::date, 'Extension por desobediencia reiterada al personal penitenciario', 40, 5, NULL, NULL),
    (15, 'Extension', (CURRENT_DATE - INTERVAL '2 years')::date, 'Extension por posesion de elementos prohibidos', 44, 5, NULL, NULL),
    (16, 'Reduccion', (CURRENT_DATE - INTERVAL '1 year 6 months')::date, 'Reduccion por conducta ejemplar', 40, 5, NULL, NULL),
    (17, 'Extension', (CURRENT_DATE - INTERVAL '1 year')::date, 'Extension por incumplimiento de las normas de la unidad', 42, 5, NULL, NULL),
    (18, 'Reduccion', (CURRENT_DATE - INTERVAL '4 months')::date, 'Reduccion por participacion en programa educativo y laboral', 38, 5, NULL, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 6 (unidad 1, 24 meses desde hace 3 anios y 4 meses): 5 ext/red + 4 traslados
    -- Duracion vigente: 24 -> 30 -> 36 -> 33 -> 38 -> 35 (fin vigente: hace 5 meses, vencida)
    -- Destino vigente: unidad 1 -> 2 -> 3 -> 4 -> 5
    -- ---------------------------------------------------------------------
    (19, 'Extension', (CURRENT_DATE - INTERVAL '3 years')::date, 'Extension por falta grave en la unidad', 30, 6, NULL, NULL),
    (20, 'Traslado',  (CURRENT_DATE - INTERVAL '2 years 9 months')::date, 'Traslado por reorganizacion de pabellones', 30, 6, 2, NULL),
    (21, 'Extension', (CURRENT_DATE - INTERVAL '2 years 6 months')::date,'Extension por agresion al personal penitenciario', 36, 6, NULL, NULL),
    (22, 'Traslado',  (CURRENT_DATE - INTERVAL '2 years 2 months')::date, 'Traslado por razones de seguridad', 36, 6, 3, NULL),
    (23, 'Reduccion', (CURRENT_DATE - INTERVAL '1 year 8 months')::date, 'Reduccion por conducta ejemplar', 33, 6, NULL, NULL),
    (24, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 4 months')::date, 'Traslado por cercania con el domicilio de la familia', 33, 6, 4, NULL),
    (25, 'Extension', (CURRENT_DATE - INTERVAL '1 year')::date, 'Extension por nueva sancion disciplinaria', 38, 6, NULL, NULL),
    (26, 'Traslado',  (CURRENT_DATE - INTERVAL '8 months')::date, 'Traslado por clausura temporal del pabellon', 38, 6, 5, NULL),
    (27, 'Reduccion', (CURRENT_DATE - INTERVAL '6 months')::date, 'Reduccion por resolucion favorable del tribunal de ejecucion', 35, 6, NULL, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 7 (unidad 2, 24 meses desde hace 2 anios y 6 meses): 4 traslados
    -- La duracion no cambia (24). Destino vigente: unidad 2 -> 3 -> 4 -> 5 -> 1
    -- Vencida (fin: hace 6 meses). Su baja se registra al final de este bloque.
    -- ---------------------------------------------------------------------
    (28, 'Traslado',  (CURRENT_DATE - INTERVAL '2 years 2 months')::date, 'Traslado por sobrepoblacion de la unidad de origen', 24, 7, 3, NULL),
    (29, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 9 months')::date, 'Traslado por razones de seguridad', 24, 7, 4, NULL),
    (30, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 3 months')::date, 'Traslado por tratamiento medico especializado', 24, 7, 5, NULL),
    (31, 'Traslado',  (CURRENT_DATE - INTERVAL '9 months')::date, 'Traslado por cercania con el domicilio de la familia', 24, 7, 1, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 9 (unidad 3, 20 meses desde hace 2 anios): 4 traslados + 1 extension
    -- Destino vigente: unidad 3 -> 4 -> 5 -> 1 -> 2. La extension (20 -> 30) lleva
    -- el fin vigente a dentro de 6 meses: la condena todavia no vencio.
    -- ---------------------------------------------------------------------
    (32, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 9 months')::date, 'Traslado por reorganizacion de pabellones', 20, 9, 4, NULL),
    (33, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year 4 months')::date, 'Traslado por razones de seguridad', 20, 9, 5, NULL),
    (34, 'Traslado',  (CURRENT_DATE - INTERVAL '1 year')::date, 'Traslado por sobrepoblacion de la unidad de origen', 20, 9, 1, NULL),
    (35, 'Traslado',  (CURRENT_DATE - INTERVAL '8 months')::date, 'Traslado por tratamiento medico especializado', 20, 9, 2, NULL),
    (36, 'Extension', (CURRENT_DATE - INTERVAL '6 months')::date, 'Extension por falta grave cometida en la unidad', 30, 9, NULL, NULL),

    -- ---------------------------------------------------------------------
    -- Condena 10 (unidad 4, 36 meses): traslado de Unidad a DOMICILIO (consulta D)
    -- El destino es el domicilio principal de la persona condenada (acusado 19,
    -- DNI 50000009 -> domicilio 23). Pasa a cumplirla en modalidad Domiciliaria.
    -- ---------------------------------------------------------------------
    (37, 'Traslado',  (CURRENT_DATE - INTERVAL '6 months')::date, 'Traslado a prision domiciliaria por razones de salud y edad', 36, 10, NULL, 23),

    -- ---------------------------------------------------------------------
    -- Condena 11 (domicilio 24, 36 meses): traslado de DOMICILIO a Unidad (consulta D)
    -- Incumplio las condiciones de la prision domiciliaria; vuelve a una unidad.
    -- ---------------------------------------------------------------------
    (38, 'Traslado',  (CURRENT_DATE - INTERVAL '5 months')::date, 'Traslado a unidad por incumplimiento de las condiciones de la domiciliaria', 36, 11, 2, NULL);

-- Baja de la condena 7 (unidad vencida con baja; consulta F).
-- Se registra despues de cargar sus traslados: trg_proteger_condena exige que
-- fecha_baja no sea anterior a la ultima modificacion (hace 9 meses).
UPDATE condena
   SET fecha_baja  = (CURRENT_DATE - INTERVAL '5 months')::date,
       motivo_baja = 'Libertad por agotamiento de la condena'
 WHERE id_condena  = 7;

-- =============================================================================
-- FIN DE LA CARGA
-- Si se llego hasta aqui, todo salio bien: se cuentan las filas cargadas.
-- Si algo fallo antes, PostgreSQL deshace el bloque y se ejecuta el EXCEPTION.
-- =============================================================================

SELECT (SELECT COUNT(*) FROM domicilio)
     + (SELECT COUNT(*) FROM persona)
     + (SELECT COUNT(*) FROM familiar)
     + (SELECT COUNT(*) FROM duenioDomicilio)
     + (SELECT COUNT(*) FROM juez)
     + (SELECT COUNT(*) FROM secretaria)
     + (SELECT COUNT(*) FROM secretario)
     + (SELECT COUNT(*) FROM fiscalia)
     + (SELECT COUNT(*) FROM unidadCarcelaria)
     + (SELECT COUNT(*) FROM causaJudicial)
     + (SELECT COUNT(*) FROM acusado)
     + (SELECT COUNT(*) FROM historialEstadoAcusado)
     + (SELECT COUNT(*) FROM condena)
     + (SELECT COUNT(*) FROM modificacionCondena)
  INTO v_filas;

RAISE NOTICE 'Base de datos poblada exitosamente con % filas', v_filas;

EXCEPTION
    WHEN OTHERS THEN
        RAISE WARNING 'Transaccion de poblado de datos fallida, error detectado: %', SQLERRM;
END;
$$;