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


