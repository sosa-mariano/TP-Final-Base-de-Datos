-- =============================================================================
-- Funcion: fn_calcular_edad
--
-- Objetivo:
-- Recibir una fecha de nacimiento y devolver los anios cumplidos a hoy
-- (CURRENT_DATE). Sirve como apoyo reutilizable (por ejemplo, en la consulta B)
-- sin almacenar la edad en la base.
--
-- Reglas:
--   - Si p_fecha_nacimiento es NULL, lanza excepcion con mensaje claro.
--   - Si p_fecha_nacimiento es posterior a CURRENT_DATE, lanza excepcion.
--   - Calcula anios cumplidos restando 1 cuando aun no llego el aniversario
--     en el anio actual.
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_calcular_edad(
    p_fecha_nacimiento DATE
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_fecha_hoy DATE := CURRENT_DATE;
    v_edad      INTEGER;
BEGIN
    IF p_fecha_nacimiento IS NULL THEN
        RAISE EXCEPTION 'La fecha de nacimiento no puede ser nula o vacia.';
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