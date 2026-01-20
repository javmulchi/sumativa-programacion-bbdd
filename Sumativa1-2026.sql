/* =========================================================

   Semana 2= Sumativa 1
   Actividad:Bloque PL/SQL anónimo, Generación de USUARIO/CLAVE
   Estudiante: Javiera Mulchi
   Fecha: 19-01

   ========================================================= */

SET SERVEROUTPUT ON;

DECLARE
  /* Fecha de proceso (paramétrica, NO fija) */
  v_fecha_proceso   DATE := SYSDATE;

  /* -----------------------------
     Variables (usar %TYPE)
     ----------------------------- */
  v_id_emp           empleado.id_emp%TYPE;
  v_run              empleado.numrun_emp%TYPE;
  v_dv               empleado.dvrun_emp%TYPE;
  v_pnombre          empleado.pnombre_emp%TYPE;
  v_snombre          empleado.snombre_emp%TYPE;
  v_appaterno        empleado.appaterno_emp%TYPE;
  v_apmaterno        empleado.apmaterno_emp%TYPE;
  v_estado_civil     estado_civil.nombre_estado_civil%TYPE;
  v_fecha_nac        empleado.fecha_nac%TYPE;
  v_fecha_contrato   empleado.fecha_contrato%TYPE;
  v_sueldo           empleado.sueldo_base%TYPE;

  v_nombre_empleado  usuario_clave.nombre_empleado%TYPE;
  v_nombre_usuario   usuario_clave.nombre_usuario%TYPE;
  v_clave_usuario    usuario_clave.clave_usuario%TYPE;

  v_total_empleados  NUMBER := 0;
  v_procesados       NUMBER := 0;

  /* Partes de usuario/clave */
  v_annos_trab        NUMBER;
  v_ec_ini            VARCHAR2(1);
  v_nom3              VARCHAR2(3);
  v_nom_len           NUMBER;
  v_sueldo_ult_dig    NUMBER;

  v_run_txt           VARCHAR2(20);
  v_run_dig3          VARCHAR2(1);
  v_anio_nac_mas2     NUMBER;

  v_sueldo_last3      NUMBER;
  v_sueldo_last3_adj  NUMBER;
  v_sueldo_last3_txt  VARCHAR2(3);

  v_letras_apellido   VARCHAR2(2);
  v_mm_yyyy           VARCHAR2(6);

  /* -----------------------------
     Cursor de empleados (SQL)
     ----------------------------- */
  CURSOR c_emp IS
    SELECT e.id_emp,
           e.numrun_emp,
           e.dvrun_emp,
           e.pnombre_emp,
           e.snombre_emp,
           e.appaterno_emp,
           e.apmaterno_emp,
           e.fecha_nac,
           e.fecha_contrato,
           e.sueldo_base,
           ec.nombre_estado_civil
      FROM empleado e
      JOIN estado_civil ec
        ON ec.id_estado_civil = e.id_estado_civil
     ORDER BY e.id_emp;

BEGIN
  /* =========================================================
     SQL dinámico: Truncar tabla destino
     ========================================================= */
  EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

  /* Total de empleados (para validar commit al final) */
  SELECT COUNT(*)
    INTO v_total_empleados
    FROM empleado;

  /* Mes y año numérico desde fecha de proceso */
  v_mm_yyyy := TO_CHAR(v_fecha_proceso, 'MMYYYY');

  /* =========================================================
     Iteración: procesar TODOS los empleados
     ========================================================= */
  FOR r IN c_emp LOOP
    /* Asignar variables base */
    v_id_emp         := r.id_emp;
    v_run            := r.numrun_emp;
    v_dv             := r.dvrun_emp;
    v_pnombre        := r.pnombre_emp;
    v_snombre        := r.snombre_emp;
    v_appaterno      := r.appaterno_emp;
    v_apmaterno      := r.apmaterno_emp;
    v_estado_civil   := r.nombre_estado_civil;
    v_fecha_nac      := r.fecha_nac;
    v_fecha_contrato := r.fecha_contrato;
    v_sueldo         := r.sueldo_base;

    /* Nombre completo (en mayúsculas) */
    v_nombre_empleado :=
      UPPER(
        v_pnombre ||
        CASE WHEN v_snombre IS NOT NULL THEN ' ' || v_snombre ELSE '' END ||
        ' ' || v_appaterno ||
        ' ' || v_apmaterno
      );

    /* ===========================
       NOMBRE_USUARIO
       =========================== */
    v_ec_ini         := SUBSTR(LOWER(v_estado_civil), 1, 1);
    v_nom3           := SUBSTR(UPPER(v_pnombre), 1, 3);
    v_nom_len        := LENGTH(v_pnombre);
    v_sueldo_ult_dig := MOD(v_sueldo, 10);

    /* Años trabajados (entero) */
    v_annos_trab := TRUNC(MONTHS_BETWEEN(v_fecha_proceso, v_fecha_contrato) / 12);

    v_nombre_usuario :=
      v_ec_ini ||
      v_nom3 ||
      TO_CHAR(v_nom_len) ||
      '*' ||
      TO_CHAR(v_sueldo_ult_dig) ||
      v_dv ||
      TO_CHAR(v_annos_trab) ||
      CASE WHEN v_annos_trab < 10 THEN 'X' ELSE '' END;

    /* ===========================
       CLAVE_USUARIO
       =========================== */
    v_run_txt  := TO_CHAR(v_run);
    v_run_dig3 := SUBSTR(v_run_txt, 3, 1); -- 3er dígito del RUN

    v_anio_nac_mas2 := EXTRACT(YEAR FROM v_fecha_nac) + 2;

    v_sueldo_last3 := MOD(v_sueldo, 1000);
    IF v_sueldo_last3 = 0 THEN
      v_sueldo_last3_adj := 999;  -- 000 - 1 => 999
    ELSE
      v_sueldo_last3_adj := v_sueldo_last3 - 1;
    END IF;
    v_sueldo_last3_txt := LPAD(TO_CHAR(v_sueldo_last3_adj), 3, '0');

    /* Letras del apellido según estado civil */
    IF UPPER(v_estado_civil) IN ('CASADO', 'ACUERDO DE UNION CIVIL') THEN
      v_letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 2));
    ELSIF UPPER(v_estado_civil) IN ('DIVORCIADO', 'SOLTERO') THEN
      v_letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 1) || SUBSTR(v_appaterno, -1, 1));
    ELSIF UPPER(v_estado_civil) = 'VIUDO' THEN
      v_letras_apellido := LOWER(SUBSTR(v_appaterno, -3, 1) || SUBSTR(v_appaterno, -2, 1));
    ELSIF UPPER(v_estado_civil) = 'SEPARADO' THEN
      v_letras_apellido := LOWER(SUBSTR(v_appaterno, -2, 2));
    ELSE
      v_letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 2));
    END IF;

    v_clave_usuario :=
      v_run_dig3 ||
      TO_CHAR(v_anio_nac_mas2) ||
      v_sueldo_last3_txt ||
      v_letras_apellido ||
      TO_CHAR(v_id_emp) ||
      v_mm_yyyy;

    /* Insert resultado */
    INSERT INTO usuario_clave
      (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
    VALUES
      (v_id_emp, v_run, v_dv, v_nombre_empleado, v_nombre_usuario, v_clave_usuario);

    v_procesados := v_procesados + 1;
  END LOOP;

  /* Commit solo si procesó todo */
  IF v_procesados = v_total_empleados THEN
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('OK: Proceso finalizado. Empleados procesados = ' || v_procesados);
  ELSE
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: Procesados=' || v_procesados || ' / Total=' || v_total_empleados);
  END IF;

EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('EXCEPCIÓN: ' || SQLERRM);
END;
/
-- Verificación:
-- SELECT * FROM usuario_clave ORDER BY id_emp;
