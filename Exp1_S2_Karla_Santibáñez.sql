/* ============================================================
   TRUCK RENTAL - BLOQUE PL/SQL ANÓNIMO
   Generación automática de NOMBRE_USUARIO y CLAVE_USUARIO
   (Simulación del módulo de seguridad - Sumativa 1)
   ============================================================ */

/* ------------------------------------------------------------
   1) Bind variable: fecha de proceso (paramétrica, sin fechas fijas)
   ------------------------------------------------------------ */
VARIABLE b_fecha_proceso DATE;
EXEC :b_fecha_proceso := SYSDATE;

DECLARE
  /* ============================================================
     (PL/SQL) Variables de control del proceso
     ============================================================ */
  v_fecha_proceso      DATE := :b_fecha_proceso; -- Bind -> proceso paramétrico
  v_id_emp             NUMBER(6) := 100;
  v_total_iteraciones  PLS_INTEGER;
  v_contador_ok        PLS_INTEGER := 0;

  /* ============================================================
     (PL/SQL) Variables %TYPE (mínimo 3, aquí se usan varias)
     ============================================================ */
  v_numrun_emp      empleado.numrun_emp%TYPE;
  v_dvrun_emp       empleado.dvrun_emp%TYPE;
  v_appaterno_emp   empleado.appaterno_emp%TYPE;
  v_apmaterno_emp   empleado.apmaterno_emp%TYPE;
  v_pnombre_emp     empleado.pnombre_emp%TYPE;
  v_snombre_emp     empleado.snombre_emp%TYPE;
  v_fecha_nac       empleado.fecha_nac%TYPE;
  v_fecha_contrato  empleado.fecha_contrato%TYPE;
  v_sueldo_base     empleado.sueldo_base%TYPE;
  v_id_est_civil    empleado.id_estado_civil%TYPE;

  v_nom_est_civil   estado_civil.nombre_estado_civil%TYPE;

  /* ============================================================
     (PL/SQL) Variables derivadas (cálculos en PL/SQL)
     ============================================================ */
  v_nombre_completo    VARCHAR2(60);

  -- Usuario
  v_letra_estcivil     CHAR(1);
  v_3letras_nombre     VARCHAR2(3);
  v_largo_pnombre      PLS_INTEGER;
  v_ult_dig_sueldo     CHAR(1);
  v_annos_trab         PLS_INTEGER;
  v_nombre_usuario     VARCHAR2(50);

  -- Clave
  v_run_txt            VARCHAR2(20);
  v_tercer_dig_run     CHAR(1);
  v_anno_nac_mas2      PLS_INTEGER;
  v_ult3_sueldo        PLS_INTEGER;
  v_ult3_sueldo_m1     PLS_INTEGER;
  v_ult3_sueldo_txt    VARCHAR2(3);
  v_2letras_apellido   VARCHAR2(2);
  v_mes_anno_bd        VARCHAR2(7);
  v_clave_usuario      VARCHAR2(50);

BEGIN
  /* ============================================================
     (PL/SQL) Total de iteraciones esperadas:
     id_emp: 100..320, paso 10 => 23 empleados
     Se calcula en PL/SQL para comparar con contador real.
     ============================================================ */
  v_total_iteraciones := TRUNC((320 - 100) / 10) + 1;

  /* ============================================================
     (SQL) TRUNCATE con SQL dinámico
     - Permite ejecutar el bloque múltiples veces sin duplicar datos
     ============================================================ */
  EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

  /* ============================================================
     (PL/SQL) Iteración por id_emp (100 a 320)
     ============================================================ */
  WHILE v_id_emp <= 320 LOOP
    BEGIN
      /* ----------------------------------------------------------
         (SQL) Obtener datos del empleado (SOLO recuperación)
         - Importante: NO se arma usuario/clave en SQL (regla del caso)
         ---------------------------------------------------------- */
      SELECT
        e.numrun_emp,
        e.dvrun_emp,
        e.appaterno_emp,
        e.apmaterno_emp,
        e.pnombre_emp,
        e.snombre_emp,
        e.fecha_nac,
        e.fecha_contrato,
        e.sueldo_base,
        e.id_estado_civil
      INTO
        v_numrun_emp,
        v_dvrun_emp,
        v_appaterno_emp,
        v_apmaterno_emp,
        v_pnombre_emp,
        v_snombre_emp,
        v_fecha_nac,
        v_fecha_contrato,
        v_sueldo_base,
        v_id_est_civil
      FROM empleado e
      WHERE e.id_emp = v_id_emp;

      /* ----------------------------------------------------------
         (SQL) Obtener el nombre del estado civil (dato maestro)
         ---------------------------------------------------------- */
      SELECT ec.nombre_estado_civil
      INTO   v_nom_est_civil
      FROM   estado_civil ec
      WHERE  ec.id_estado_civil = v_id_est_civil;

      /* ============================================================
         (PL/SQL) Construcción del nombre completo (formato esperado)
         ============================================================ */
      v_nombre_completo :=
        TRIM(
          v_pnombre_emp || ' ' ||
          NVL(v_snombre_emp, '') || ' ' ||
          v_appaterno_emp || ' ' ||
          v_apmaterno_emp
        );

      /* ============================================================
         (PL/SQL) Cálculo de años trabajados (paramétrico)
         - Se usa v_fecha_proceso (bind), no fechas fijas
         - Redondeo a entero (TRUNC)
         ============================================================ */
      v_annos_trab := ROUND(MONTHS_BETWEEN(v_fecha_proceso, v_fecha_contrato) / 12);

      /* ============================================================
         (PL/SQL) Generación NOMBRE_USUARIO según reglas:
         1) 1ra letra estado civil (minúscula)
         2) 3 primeras letras primer nombre (minúscula)
         3) largo del primer nombre
         4) '*'
         5) último dígito sueldo base
         6) dv del RUN
         7) años trabajados
         8) si < 10 años -> agregar 'X'
         ============================================================ */
      v_letra_estcivil := LOWER(SUBSTR(TRIM(v_nom_est_civil), 1, 1));
      v_3letras_nombre := UPPER(SUBSTR(TRIM(v_pnombre_emp), 1, 3));
      v_largo_pnombre  := LENGTH(TRIM(v_pnombre_emp));

      v_ult_dig_sueldo :=
        SUBSTR(TO_CHAR(v_sueldo_base), LENGTH(TO_CHAR(v_sueldo_base)), 1);

      v_nombre_usuario :=
        v_letra_estcivil ||
        v_3letras_nombre ||
        TO_CHAR(v_largo_pnombre) ||
        '*' ||
        v_ult_dig_sueldo ||
        v_dvrun_emp ||
        TO_CHAR(v_annos_trab);

      IF v_annos_trab < 10 THEN
        v_nombre_usuario := v_nombre_usuario || 'X';
      END IF;

      /* ============================================================
         (PL/SQL) Generación CLAVE_USUARIO según reglas:
         1) 3er dígito del RUN
         2) año nacimiento + 2
         3) últimos 3 dígitos sueldo base - 1
         4) 2 letras del apellido paterno según estado civil (minúscula)
         5) id_emp
         6) mes+año (MMYYYY) de la BD (según fecha de proceso)
         ============================================================ */

      /* RUN como texto con padding para asegurar substr seguro */
      v_run_txt := LPAD(TO_CHAR(v_numrun_emp), 10, '0');
      v_tercer_dig_run := SUBSTR(v_run_txt, 3, 1);

      v_anno_nac_mas2 := EXTRACT(YEAR FROM v_fecha_nac) + 2;

      v_ult3_sueldo := MOD(v_sueldo_base, 1000);
      v_ult3_sueldo_m1 := v_ult3_sueldo - 1;

      /* Evitar negativo: si era 000, pasa a 999 */
      IF v_ult3_sueldo_m1 < 0 THEN
        v_ult3_sueldo_m1 := v_ult3_sueldo_m1 + 1000;
      END IF;

      v_ult3_sueldo_txt := LPAD(TO_CHAR(v_ult3_sueldo_m1), 3, '0');

      /* Dos letras del apellido paterno según estado civil */
      IF UPPER(v_nom_est_civil) LIKE 'CASAD%' OR
         UPPER(v_nom_est_civil) LIKE '%UNION%' OR
         UPPER(v_nom_est_civil) LIKE '%ACUERDO%' THEN
        -- Casado / Unión civil: 2 primeras letras
        v_2letras_apellido := LOWER(SUBSTR(v_appaterno_emp, 1, 2));

      ELSIF UPPER(v_nom_est_civil) LIKE 'DIVORCIAD%' OR
            UPPER(v_nom_est_civil) LIKE 'SOLTER%' THEN
        -- Divorciado / Soltero: 1ra y última
        v_2letras_apellido := LOWER(
          SUBSTR(v_appaterno_emp, 1, 1) ||
          SUBSTR(v_appaterno_emp, LENGTH(v_appaterno_emp), 1)
        );

      ELSIF UPPER(v_nom_est_civil) LIKE 'VIUD%' THEN
        -- Viudo: antepenúltima y penúltima
        v_2letras_apellido := LOWER(
          SUBSTR(v_appaterno_emp, LENGTH(v_appaterno_emp) - 2, 2)
        );

      ELSIF UPPER(v_nom_est_civil) LIKE 'SEPARAD%' THEN
        -- Separado: 2 últimas letras
        v_2letras_apellido := LOWER(
          SUBSTR(v_appaterno_emp, LENGTH(v_appaterno_emp) - 1, 2)
        );

      ELSE
        -- Estado civil no esperado: fallback 2 primeras
        v_2letras_apellido := LOWER(SUBSTR(v_appaterno_emp, 1, 2));
      END IF;

      /* Mes y año numérico (MMYYYY) según fecha de proceso */
      v_mes_anno_bd := '0' || TO_CHAR(v_fecha_proceso, 'MMYYYY');

      v_clave_usuario :=
        v_tercer_dig_run ||
        TO_CHAR(v_anno_nac_mas2) ||
        v_ult3_sueldo_txt ||
        v_2letras_apellido ||
        TO_CHAR(v_id_emp) ||
        v_mes_anno_bd;

      /* ----------------------------------------------------------
         (SQL) Insertar el registro final en USUARIO_CLAVE
         ---------------------------------------------------------- */
      INSERT INTO usuario_clave
        (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
      VALUES
        (v_id_emp, v_numrun_emp, v_dvrun_emp, v_nombre_completo, v_nombre_usuario, v_clave_usuario);

      /* (PL/SQL) Contador de iteraciones exitosas */
      v_contador_ok := v_contador_ok + 1;

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        /* (PL/SQL) Si no existe el empleado en ese id_emp, no insertamos
           y el contador NO sube -> así se detecta proceso incompleto. */
        NULL;

      WHEN OTHERS THEN
        /* (PL/SQL) Error inesperado: revertir y cortar ejecución */
        ROLLBACK;
        RAISE;
    END;

    /* (PL/SQL) Avance de iteración: id_emp en tramos de 10 */
    v_id_emp := v_id_emp + 10;
  END LOOP;

  /* ============================================================
     (PL/SQL) Confirmación de transacciones:
     - COMMIT solo si se completaron todas las iteraciones esperadas
     ============================================================ */
  IF v_contador_ok = v_total_iteraciones THEN
    COMMIT;
  ELSE
    ROLLBACK;
    RAISE_APPLICATION_ERROR(
      -20001,
      'Proceso incompleto: se esperaban ' || v_total_iteraciones ||
      ' empleados (100..320) y se procesaron ' || v_contador_ok || '.'
    );
  END IF;

END;
/

/*
    Validación del proceso
*/

SELECT *
FROM usuario_clave
ORDER BY id_emp;

-- SELECT * FROM EMPLEADO WHERE ID_EMP BETWEEN 100 AND 320 ORDER BY ID_EMP;
-- SELECT * FROM ESTADO_CIVIL ORDER BY ID_ESTADO_CIVIL;