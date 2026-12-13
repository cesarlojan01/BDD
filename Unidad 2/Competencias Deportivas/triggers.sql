-- =====================================================================
--  db_competencias_deportivas  -  TRIGGERS DE REGLAS DE NEGOCIO
--  Reglas tomadas del informe "Juegos Deportivos Estudiantiles
--  Intercarreras UNL - Noviembre 2026".
--
--  9 triggers que hacen cumplir 18 reglas del documento.
--
--  IMPORTANTE: ejecutar DESPUES de cargar los datos. Un trigger
--  BEFORE INSERT no revisa las filas que ya existen, solo las nuevas.
-- =====================================================================
USE db_competencias_deportivas;

-- Los dos triggers que venian en el dump: uno con el cuerpo vacio y
-- otro con SELECT ... INTO sin WHERE, que provoca el error 1172.
DROP TRIGGER IF EXISTS `trg_estudiante_fecha_inscripcion`;
DROP TRIGGER IF EXISTS `trg_estudiante_fecha_inscripciones`;

DROP TRIGGER IF EXISTS `trg_registro_delegacion_bi`;
DROP TRIGGER IF EXISTS `trg_nomina_deportista_bi`;
DROP TRIGGER IF EXISTS `trg_plantilla_equipo_bi`;
DROP TRIGGER IF EXISTS `trg_inscripcion_prueba_bi`;
DROP TRIGGER IF EXISTS `trg_sancion_deportiva_bi`;
DROP TRIGGER IF EXISTS `trg_encuentro_bi`;
DROP TRIGGER IF EXISTS `trg_encuentro_individual_bi`;
DROP TRIGGER IF EXISTS `trg_presupuesto_detalle_ai`;
DROP TRIGGER IF EXISTS `trg_presupuesto_detalle_au`;
DROP TRIGGER IF EXISTS `trg_presupuesto_detalle_ad`;

DELIMITER //

-- =====================================================================
-- TRIGGER 1 - REGISTRO DE LA DELEGACION
--
-- Regla 1.1  "Plazo maximo para el pago de inscripcion y envio nomina de
--             jugadores sera el dia viernes 30 de octubre del 2026 a las 18h00"
-- Regla 1.2  "Cada equipo debe designar un representante, delegado, quien
--             tendra voz y voto" -> el delegado es de esa carrera
-- =====================================================================
CREATE TRIGGER `trg_registro_delegacion_bi`
BEFORE INSERT ON `registro_delegacion` FOR EACH ROW
BEGIN
    DECLARE v_ini DATE;
    DECLARE v_fin DATE;
    DECLARE v_carrera_delegado INT;

    -- OJO: el WHERE es obligatorio. Sin el, SELECT ... INTO lee las 3
    -- competencias y MySQL lanza el error 1172.
    SELECT DATE(fecha_inscripcion_inicio), DATE(fecha_inscripcion_final)
      INTO v_ini, v_fin
      FROM competencia
     WHERE id_competencia = NEW.id_competencia;

    IF v_ini IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'La competencia indicada no existe';
    END IF;

    -- Regla 1.1
    IF NEW.fecha_registro < v_ini OR NEW.fecha_registro > v_fin THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Fuera del plazo de inscripcion de la competencia';
    END IF;

    -- Regla 1.2
    SELECT id_carrera INTO v_carrera_delegado
      FROM estudiante WHERE id_estudiante = NEW.id_delegado;

    IF v_carrera_delegado IS NULL OR v_carrera_delegado <> NEW.id_carrera THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El delegado debe ser estudiante de la carrera que se registra';
    END IF;

END//

-- =====================================================================
-- TRIGGER 2 - NOMINA DE DEPORTISTAS
--
-- Regla 2.1  "...el aporte de dos dolares por concepto de inscripcion de
--             cada participante"  -> la cuota es de 2.00
-- Regla 2.2  El deportista representa a la carrera que lo inscribe
-- Regla 2.3  La nomina se envia dentro del mismo plazo del registro
-- =====================================================================
CREATE TRIGGER `trg_nomina_deportista_bi`
BEFORE INSERT ON `nomina_deportista` FOR EACH ROW
BEGIN
    DECLARE v_carrera_registro INT;
    DECLARE v_carrera_deportista INT;
    DECLARE v_fecha_registro DATE;
    DECLARE v_competencia INT;
    DECLARE v_fin DATE;

    SELECT id_carrera, fecha_registro, id_competencia
      INTO v_carrera_registro, v_fecha_registro, v_competencia
      FROM registro_delegacion
     WHERE id_registro_delegacion = NEW.id_registro_delegacion;

    SELECT id_carrera INTO v_carrera_deportista
      FROM estudiante WHERE id_estudiante = NEW.id_estudiante;

    -- Regla 2.2
    IF v_carrera_deportista <> v_carrera_registro THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El deportista no pertenece a la carrera registrada';
    END IF;

    -- Regla 2.3
    SELECT DATE(fecha_inscripcion_final) INTO v_fin
      FROM competencia WHERE id_competencia = v_competencia;

    IF v_fecha_registro > v_fin THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'La nomina se envia fuera del plazo de inscripcion';
    END IF;

    -- Regla 2.1: si no mandan el monto, se cobra la cuota; nunca menos de 2
    IF NEW.monto IS NULL OR NEW.monto = 0 THEN
        SET NEW.monto = 2.00;
    END IF;
    IF NEW.monto < 2.00 THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'La cuota de inscripcion no puede ser menor a 2.00 dolares';
    END IF;
END//

-- =====================================================================
-- TRIGGER 3 - PLANTILLA DEL EQUIPO
--
-- Regla 3.1  "Categorias: Damas y Varones" -> el genero debe coincidir
-- Regla 3.2  El jugador sale de la nomina de la misma carrera
-- Regla 3.3  "podran inscribir un maximo de 12 y un minimo de 8 jugadores"
--            (baloncesto) y "un maximo de 18 y un minimo de 9" (futbol 9)
-- Regla 3.4  Un solo capitan por equipo
-- =====================================================================
CREATE TRIGGER `trg_plantilla_equipo_bi`
BEFORE INSERT ON `plantilla_equipo` FOR EACH ROW
BEGIN
    DECLARE v_reg_equipo INT;
    DECLARE v_reg_nomina INT;
    DECLARE v_max INT;
    DECLARE v_actual INT;
    DECLARE v_capitanes INT;
    DECLARE v_genero_rama CHAR(1);
    DECLARE v_genero_est  CHAR(1);
    DECLARE v_disciplina VARCHAR(75);

    SELECT e.id_registro_delegacion, r.genero, d.max_jugadores, d.nombre
      INTO v_reg_equipo, v_genero_rama, v_max, v_disciplina
      FROM equipo e
      JOIN disciplina_categoria dc ON dc.id_disciplina_categoria = e.id_disciplina_categoria
      JOIN rama r        ON r.id_rama       = dc.id_rama
      JOIN disciplina d  ON d.id_disciplina = dc.id_disciplina
     WHERE e.id_equipo = NEW.id_equipo;

    SELECT n.id_registro_delegacion, es.genero
      INTO v_reg_nomina, v_genero_est
      FROM nomina_deportista n
      JOIN estudiante es ON es.id_estudiante = n.id_estudiante
     WHERE n.id_nomina_deportista = NEW.id_nomina_deportista;

    -- Regla 3.2
    IF v_reg_equipo <> v_reg_nomina THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El jugador no esta en la nomina de la carrera de este equipo';
    END IF;

    -- Regla 3.1
    IF v_genero_rama IS NOT NULL AND v_genero_rama <> v_genero_est THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El genero del deportista no corresponde a la rama del equipo';
    END IF;

    -- Regla 3.3
    SELECT COUNT(*) INTO v_actual FROM plantilla_equipo WHERE id_equipo = NEW.id_equipo;
    IF v_max IS NOT NULL AND v_actual >= v_max THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El equipo ya alcanzo el maximo de jugadores de la disciplina';
    END IF;

    -- Regla 3.4
    IF NEW.es_capitan THEN
        SELECT COUNT(*) INTO v_capitanes
          FROM plantilla_equipo WHERE id_equipo = NEW.id_equipo AND es_capitan = 1;
        IF v_capitanes > 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'El equipo ya tiene capitan designado';
        END IF;
    END IF;
END//

-- =====================================================================
-- TRIGGER 4 - INSCRIPCION A PRUEBAS INDIVIDUALES
--
-- Regla 4.1  El genero debe coincidir con la rama de la prueba
-- Regla 4.2  La inscripcion cae dentro del plazo de la competencia
-- Regla 4.3  Solo se inscribe a pruebas individuales, no a deportes de conjunto
-- =====================================================================
CREATE TRIGGER `trg_inscripcion_prueba_bi`
BEFORE INSERT ON `inscripcion_prueba` FOR EACH ROW
BEGIN
    DECLARE v_genero_rama CHAR(1);
    DECLARE v_genero_est  CHAR(1);
    DECLARE v_modalidad VARCHAR(20);
    DECLARE v_competencia INT;
    DECLARE v_ini DATE;
    DECLARE v_fin DATE;

    SELECT r.genero, d.modalidad
      INTO v_genero_rama, v_modalidad
      FROM disciplina_categoria dc
      JOIN rama r       ON r.id_rama       = dc.id_rama
      JOIN disciplina d ON d.id_disciplina = dc.id_disciplina
     WHERE dc.id_disciplina_categoria = NEW.id_disciplina_categoria;

    SELECT es.genero, rd.id_competencia
      INTO v_genero_est, v_competencia
      FROM nomina_deportista n
      JOIN estudiante es           ON es.id_estudiante = n.id_estudiante
      JOIN registro_delegacion rd  ON rd.id_registro_delegacion = n.id_registro_delegacion
     WHERE n.id_nomina_deportista = NEW.id_nomina_deportista;

    -- Regla 4.1
    IF v_genero_rama IS NOT NULL AND v_genero_rama <> v_genero_est THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El genero del deportista no corresponde a la rama de la prueba';
    END IF;

    -- Regla 4.3
    IF v_modalidad <> 'INDIVIDUAL' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Los deportes de conjunto se inscriben por equipo, no por deportista';
    END IF;

    -- Regla 4.2
    SELECT DATE(fecha_inscripcion_inicio), DATE(fecha_inscripcion_final)
      INTO v_ini, v_fin
      FROM competencia WHERE id_competencia = v_competencia;

    IF DATE(NEW.fecha_inscripcion) < v_ini OR DATE(NEW.fecha_inscripcion) > v_fin THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'La inscripcion a la prueba esta fuera del plazo';
    END IF;
END//

-- =====================================================================
-- TRIGGER 5 - SANCIONES
--
-- Regla 5.1  "Los jugadores que sean sancionados con tarjeta roja, tendran
--             un partido de suspension mas 2 dolares de multa"
-- Regla 5.2  "Los jugadores que acumulen dos tarjetas amarillas tendran la
--             suspension de un partido mas la cancelacion de 1 dolar por tarjeta"
-- Regla 5.3  Solo se sanciona a un jugador que haya estado en ese partido
-- =====================================================================
CREATE TRIGGER `trg_sancion_deportiva_bi`
BEFORE INSERT ON `sancion_deportiva` FOR EACH ROW
BEGIN
    DECLARE v_jugo INT;
    DECLARE v_amarillas INT;

    -- Regla 5.3: el jugador debe pertenecer a uno de los dos equipos del encuentro
    SELECT COUNT(*) INTO v_jugo
      FROM encuentro en
      JOIN plantilla_equipo p
        ON p.id_equipo IN (en.id_equipo_local, en.id_equipo_visitante)
     WHERE en.id_encuentro = NEW.id_encuentro
       AND p.id_nomina_deportista = NEW.id_nomina_deportista;

    IF v_jugo = 0 THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'El deportista sancionado no jugo ese encuentro';
    END IF;

    -- Regla 5.1
    IF NEW.tipo = 'ROJA' THEN
        IF NEW.multa = 0 THEN SET NEW.multa = 2.00; END IF;
        SET NEW.partidos_suspension = GREATEST(NEW.partidos_suspension, 1);

    -- Regla 5.2
    ELSEIF NEW.tipo = 'AMARILLA' THEN
        IF NEW.multa = 0 THEN SET NEW.multa = 1.00; END IF;

        SELECT COUNT(*) INTO v_amarillas
          FROM sancion_deportiva
         WHERE id_nomina_deportista = NEW.id_nomina_deportista
           AND tipo = 'AMARILLA';

        -- esta tarjeta es la segunda, la cuarta, la sexta...
        IF MOD(v_amarillas + 1, 2) = 0 THEN
            SET NEW.partidos_suspension = GREATEST(NEW.partidos_suspension, 1);
            SET NEW.descripcion = CONCAT(COALESCE(NEW.descripcion,''),
                                         ' [Suspendido por acumulacion de amarillas]');
        END IF;
    END IF;
END//

-- =====================================================================
-- TRIGGER 6 - ENCUENTROS
--
-- Regla 6.1  "Pasado los 10 minutos de la hora de inicio del partido, si uno
--             de los equipos no esta presente, se declarara ganador al equipo
--             contrario" y en futbol 9 "con un marcador de 3 a 0"
-- Regla 6.2  Los dos equipos deben ser de la disciplina y rama de esa fase
-- Regla 6.3  Un partido JUGADO necesita marcador
-- =====================================================================
CREATE TRIGGER `trg_encuentro_bi`
BEFORE INSERT ON `encuentro` FOR EACH ROW
BEGIN
    DECLARE v_dc_fase  INT;
    DECLARE v_dc_local INT;
    DECLARE v_dc_visit INT;
    DECLARE v_disciplina VARCHAR(75);

    SELECT f.id_disciplina_categoria, d.nombre
      INTO v_dc_fase, v_disciplina
      FROM fase_grupo f
      JOIN disciplina_categoria dc ON dc.id_disciplina_categoria = f.id_disciplina_categoria
      JOIN disciplina d            ON d.id_disciplina = dc.id_disciplina
     WHERE f.id_fase_grupo = NEW.id_fase_grupo;

    SELECT id_disciplina_categoria INTO v_dc_local
      FROM equipo WHERE id_equipo = NEW.id_equipo_local;
    SELECT id_disciplina_categoria INTO v_dc_visit
      FROM equipo WHERE id_equipo = NEW.id_equipo_visitante;

    -- Regla 6.2
    IF v_dc_local <> v_dc_fase OR v_dc_visit <> v_dc_fase THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Los equipos no corresponden a la disciplina y rama de esta fase';
    END IF;

    -- Regla 6.1
    IF NEW.walkover THEN
        IF NEW.id_equipo_ganador IS NULL THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Un partido por no presentarse debe indicar el equipo ganador';
        END IF;
        IF v_disciplina = 'Futbol 9' THEN
            IF NEW.id_equipo_ganador = NEW.id_equipo_local THEN
                SET NEW.puntaje_local = 3, NEW.puntaje_visitante = 0;
            ELSE
                SET NEW.puntaje_local = 0, NEW.puntaje_visitante = 3;
            END IF;
        END IF;
        SET NEW.estado = 'JUGADO';
    END IF;

    -- Regla 6.3
    IF NEW.estado = 'JUGADO'
       AND (NEW.puntaje_local IS NULL OR NEW.puntaje_visitante IS NULL) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Un partido jugado debe registrar el marcador de los dos equipos';
    END IF;
END//


-- =====================================================================
-- TRIGGER 7 - ENCUENTROS UNO CONTRA UNO  (ajedrez y tenis de mesa)
--
-- Regla 7.1  Los dos jugadores deben estar inscritos en esa misma prueba
-- Regla 7.2  Solo valen en disciplinas individuales
-- Regla 7.3  Tablas y ganador se excluyen: en ajedrez 0.5-0.5 no tiene ganador
-- Regla 7.4  Un encuentro JUGADO necesita el puntaje de los dos
-- =====================================================================
CREATE TRIGGER `trg_encuentro_individual_bi`
BEFORE INSERT ON `encuentro_individual` FOR EACH ROW
BEGIN
    DECLARE v_dc_fase INT;
    DECLARE v_dc_a    INT;
    DECLARE v_dc_b    INT;
    DECLARE v_modalidad VARCHAR(20);

    SELECT f.id_disciplina_categoria, d.modalidad
      INTO v_dc_fase, v_modalidad
      FROM fase_grupo f
      JOIN disciplina_categoria dc ON dc.id_disciplina_categoria = f.id_disciplina_categoria
      JOIN disciplina d            ON d.id_disciplina = dc.id_disciplina
     WHERE f.id_fase_grupo = NEW.id_fase_grupo;

    SELECT id_disciplina_categoria INTO v_dc_a
      FROM inscripcion_prueba WHERE id_inscripcion_prueba = NEW.id_inscripcion_a;
    SELECT id_disciplina_categoria INTO v_dc_b
      FROM inscripcion_prueba WHERE id_inscripcion_prueba = NEW.id_inscripcion_b;

    -- Regla 7.2
    IF v_modalidad <> 'INDIVIDUAL' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Los encuentros uno contra uno son solo de disciplinas individuales';
    END IF;

    -- Regla 7.1
    IF v_dc_a <> v_dc_fase OR v_dc_b <> v_dc_fase THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Los jugadores no estan inscritos en la prueba de esta fase';
    END IF;

    -- Regla 7.3
    IF NEW.tablas = 1 AND NEW.id_inscripcion_ganadora IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Un encuentro en tablas no puede tener ganador';
    END IF;

    -- Regla 7.1b: no se puede jugar contra uno mismo lo valida el CHECK,
    -- aqui se cierra el caso del walkover sin ganador
    IF NEW.walkover = 1 AND NEW.id_inscripcion_ganadora IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Un encuentro por no presentarse debe indicar el ganador';
    END IF;
    IF NEW.walkover = 1 THEN SET NEW.estado = 'JUGADO'; END IF;

    -- Regla 7.4
    IF NEW.estado = 'JUGADO'
       AND (NEW.puntaje_a IS NULL OR NEW.puntaje_b IS NULL) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Un encuentro jugado debe registrar el puntaje de los dos jugadores';
    END IF;
END//

-- =====================================================================
-- TRIGGERS 8 y 9 - PRESUPUESTO
--
-- Regla 8.1  valor_total es la suma de los detalles; no se escribe a mano.
--            Asi no vuelve a pasar lo del informe, donde el consolidado
--            (1194 dolares) no coincide con la suma de las fichas (1328).
-- =====================================================================
CREATE TRIGGER `trg_presupuesto_detalle_ai`
AFTER INSERT ON `presupuesto_detalle` FOR EACH ROW
BEGIN
    UPDATE presupuesto
       SET valor_total = (SELECT COALESCE(SUM(subtotal),0) FROM presupuesto_detalle
                           WHERE id_presupuesto = NEW.id_presupuesto)
     WHERE id_presupuesto = NEW.id_presupuesto;
END//

CREATE TRIGGER `trg_presupuesto_detalle_au`
AFTER UPDATE ON `presupuesto_detalle` FOR EACH ROW
BEGIN
    UPDATE presupuesto
       SET valor_total = (SELECT COALESCE(SUM(subtotal),0) FROM presupuesto_detalle
                           WHERE id_presupuesto = NEW.id_presupuesto)
     WHERE id_presupuesto = NEW.id_presupuesto;
END//

CREATE TRIGGER `trg_presupuesto_detalle_ad`
AFTER DELETE ON `presupuesto_detalle` FOR EACH ROW
BEGIN
    UPDATE presupuesto
       SET valor_total = (SELECT COALESCE(SUM(subtotal),0) FROM presupuesto_detalle
                           WHERE id_presupuesto = OLD.id_presupuesto)
     WHERE id_presupuesto = OLD.id_presupuesto;
END//

DELIMITER ;

-- =====================================================================
--  Para ver los triggers creados:
--      SHOW TRIGGERS FROM db_competencias_deportivas;
-- =====================================================================