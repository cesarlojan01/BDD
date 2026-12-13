-- =====================================================================
--  db_competencias_deportivas  -  ESTRUCTURA COMPLETA
--  Juegos Deportivos Estudiantiles Intercarreras UNL 2026
--
--  22 tablas. El script borra lo que exista y lo vuelve a crear, asi que
--  se puede ejecutar las veces que haga falta.
--
--  CAMBIOS RESPECTO AL MODELO ANTERIOR
--  -----------------------------------
--  ELIMINADA   categoria                  -> estaba vacia y nadie la usaba; su
--                                            papel lo cumple rama
--  NUEVA       encuentro_individual       -> partidas de ajedrez y cruces de
--                                            tenis de mesa (uno contra uno)
--  NUEVA       presupuesto                -> presupuesto por disciplina
--  NUEVA       presupuesto_detalle        -> medallas, trofeos, pintura
--  AMPLIADA    disciplina                 -> puntos por victoria/empate/derrota,
--                                            tolerancia y minimo en cancha
--  AMPLIADA    disciplina_categoria       -> unidad de medida de la prueba
--  AMPLIADA    inscripcion_prueba         -> monto y pagado (atletismo cobra
--                                            2 dolares por cada prueba)
--  AMPLIADA    resultado_prueba_individual-> acepta el resultado de un equipo,
--                                            para los relevos 4x100
--  CORREGIDA   competencia                -> AUTO_INCREMENT y DATETIME
--  CORREGIDA   estudiante                 -> nombres y genero obligatorios,
--                                            correo VARCHAR UNIQUE
-- =====================================================================

CREATE DATABASE IF NOT EXISTS db_competencias_deportivas CHARACTER SET utf8mb4;
USE db_competencias_deportivas;

-- ---------------------------------------------------------------------
--  BORRADO EN ORDEN INVERSO A LAS DEPENDENCIAS
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS `presupuesto_detalle`;
DROP TABLE IF EXISTS `presupuesto`;
DROP TABLE IF EXISTS `premiacion`;
DROP TABLE IF EXISTS `sancion_deportiva`;
DROP TABLE IF EXISTS `resultado_prueba_individual`;
DROP TABLE IF EXISTS `encuentro_individual`;
DROP TABLE IF EXISTS `encuentro`;
DROP TABLE IF EXISTS `inscripcion_prueba`;
DROP TABLE IF EXISTS `plantilla_equipo`;
DROP TABLE IF EXISTS `equipo`;
DROP TABLE IF EXISTS `fase_grupo`;
DROP TABLE IF EXISTS `nomina_deportista`;
DROP TABLE IF EXISTS `registro_delegacion`;
DROP TABLE IF EXISTS `juez_arbitro`;
DROP TABLE IF EXISTS `escenario`;
DROP TABLE IF EXISTS `disciplina_categoria`;
DROP TABLE IF EXISTS `disciplina`;
DROP TABLE IF EXISTS `rama`;
DROP TABLE IF EXISTS `competencia`;
DROP TABLE IF EXISTS `estudiante`;
DROP TABLE IF EXISTS `carrera`;
DROP TABLE IF EXISTS `facultad`;
DROP TABLE IF EXISTS `categoria`;   -- tabla retirada del modelo


-- =====================================================================
--  1. ESTRUCTURA UNIVERSITARIA
-- =====================================================================

-- 1. facultad   (depende de: ninguna)
CREATE TABLE `facultad` (
  `id_facultad` INT NOT NULL AUTO_INCREMENT,
  `nombre`      VARCHAR(150) NOT NULL,
  `siglas`      VARCHAR(10)  NOT NULL,
  PRIMARY KEY (`id_facultad`),
  UNIQUE KEY `uq_facultad_siglas` (`siglas`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. carrera   (depende de: facultad)
CREATE TABLE `carrera` (
  `id_carrera`  INT NOT NULL AUTO_INCREMENT,
  `nombre`      VARCHAR(120) NOT NULL,
  `id_facultad` INT NOT NULL,
  PRIMARY KEY (`id_carrera`),
  UNIQUE KEY `uq_carrera_nombre` (`nombre`),
  CONSTRAINT `fk_carrera_facultad` FOREIGN KEY (`id_facultad`)
    REFERENCES `facultad` (`id_facultad`) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. estudiante   (depende de: carrera)
CREATE TABLE `estudiante` (
  `id_estudiante`        INT NOT NULL AUTO_INCREMENT,
  `cedula`               VARCHAR(10)  NOT NULL,
  `nombres`              VARCHAR(80)  NOT NULL,
  `apellidos`            VARCHAR(80)  NOT NULL,
  `genero`               ENUM('M','F') NOT NULL,
  `fecha_nacimiento`     DATE NOT NULL,
  `correo_institucional` VARCHAR(100) DEFAULT NULL,
  `id_carrera`           INT NOT NULL,
  PRIMARY KEY (`id_estudiante`),
  UNIQUE KEY `uq_estudiante_cedula` (`cedula`),
  UNIQUE KEY `uq_estudiante_correo` (`correo_institucional`),
  CONSTRAINT `fk_estudiante_carrera` FOREIGN KEY (`id_carrera`)
    REFERENCES `carrera` (`id_carrera`) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =====================================================================
--  2. CATALOGOS DEL CAMPEONATO
-- =====================================================================

-- 4. competencia   (depende de: ninguna)
CREATE TABLE `competencia` (
  `id_competencia`           INT NOT NULL AUTO_INCREMENT,
  `nombre`                   VARCHAR(150) NOT NULL,
  `fecha_inicio`             DATE NOT NULL,
  `fecha_fin`                DATE NOT NULL,
  `fecha_inscripcion_inicio` DATETIME NOT NULL,
  `fecha_inscripcion_final`  DATETIME NOT NULL,
  `cuota_inscripcion`        DECIMAL(6,2) NOT NULL DEFAULT 2.00,
  PRIMARY KEY (`id_competencia`),
  CONSTRAINT `chk_competencia_fechas` CHECK (`fecha_fin` >= `fecha_inicio`),
  CONSTRAINT `chk_competencia_insc`   CHECK (`fecha_inscripcion_final` >= `fecha_inscripcion_inicio`),
  CONSTRAINT `chk_competencia_cierre` CHECK (DATE(`fecha_inscripcion_final`) <= `fecha_inicio`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. rama   (depende de: ninguna)   Damas / Varones
CREATE TABLE `rama` (
  `id_rama` INT NOT NULL AUTO_INCREMENT,
  `nombre`  VARCHAR(30) NOT NULL,
  `genero`  CHAR(1) DEFAULT NULL,          -- NULL = mixta
  PRIMARY KEY (`id_rama`),
  UNIQUE KEY `uq_rama_nombre` (`nombre`),
  CONSTRAINT `chk_rama_genero` CHECK (`genero` IN ('F','M'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 6. disciplina   (depende de: ninguna)
CREATE TABLE `disciplina` (
  `id_disciplina`       INT NOT NULL AUTO_INCREMENT,
  `nombre`              VARCHAR(75) NOT NULL,
  `modalidad`           VARCHAR(20) NOT NULL,
  `reglamento`          VARCHAR(60) DEFAULT NULL,
  `min_jugadores`       INT DEFAULT NULL,   -- 8 baloncesto, 9 futbol 9
  `max_jugadores`       INT DEFAULT NULL,   -- 12 baloncesto, 18 futbol 9
  `min_en_cancha`       INT DEFAULT NULL,   -- 4 baloncesto, 3 ecuavoley
  `tolerancia_minutos`  INT NOT NULL DEFAULT 10,
  `puntos_victoria`     DECIMAL(3,1) NOT NULL DEFAULT 2.0,  -- futbol 3, ajedrez 1
  `puntos_empate`       DECIMAL(3,1) NOT NULL DEFAULT 0.0,  -- ajedrez 0.5 (tablas)
  `puntos_derrota`      DECIMAL(3,1) NOT NULL DEFAULT 0.0,  -- baloncesto FIBA 1
  PRIMARY KEY (`id_disciplina`),
  UNIQUE KEY `uq_disciplina_nombre` (`nombre`),
  CONSTRAINT `chk_disciplina_modalidad` CHECK (`modalidad` IN ('INDIVIDUAL','CONJUNTO')),
  CONSTRAINT `chk_disciplina_cupo`
    CHECK (`max_jugadores` IS NULL OR `min_jugadores` IS NULL OR `max_jugadores` >= `min_jugadores`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 7. disciplina_categoria   (depende de: disciplina, rama)
--    Es lo que entrega medallas: "Baloncesto Damas", "800 m planos Varones".
CREATE TABLE `disciplina_categoria` (
  `id_disciplina_categoria` INT NOT NULL AUTO_INCREMENT,
  `id_disciplina`           INT NOT NULL,
  `id_rama`                 INT NOT NULL,
  `nombre`                  VARCHAR(75) NOT NULL,
  `unidad`                  VARCHAR(10) DEFAULT NULL,   -- la define la prueba
  PRIMARY KEY (`id_disciplina_categoria`),
  UNIQUE KEY `uq_discat` (`id_disciplina`,`id_rama`,`nombre`),
  CONSTRAINT `fk_discat_disciplina` FOREIGN KEY (`id_disciplina`)
    REFERENCES `disciplina` (`id_disciplina`),
  CONSTRAINT `fk_discat_rama` FOREIGN KEY (`id_rama`) REFERENCES `rama` (`id_rama`),
  CONSTRAINT `chk_discat_unidad` CHECK (`unidad` IN ('SEGUNDOS','METROS','PUNTOS'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 8. escenario   (depende de: ninguna)
CREATE TABLE `escenario` (
  `id_escenario` INT NOT NULL AUTO_INCREMENT,
  `nombre`       VARCHAR(100) NOT NULL,
  `ubicacion`    VARCHAR(150) DEFAULT NULL,
  `capacidad`    INT DEFAULT NULL,
  PRIMARY KEY (`id_escenario`),
  UNIQUE KEY `uq_escenario_nombre` (`nombre`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 9. juez_arbitro   (depende de: disciplina)
CREATE TABLE `juez_arbitro` (
  `id_juez_arbitro` INT NOT NULL AUTO_INCREMENT,
  `cedula`          VARCHAR(10) NOT NULL,
  `nombres`         VARCHAR(80) NOT NULL,
  `apellidos`       VARCHAR(80) NOT NULL,
  `tipo`            VARCHAR(10) NOT NULL,   -- INTERNO (vinculacion) / EXTERNO (oficial)
  `id_disciplina`   INT DEFAULT NULL,
  PRIMARY KEY (`id_juez_arbitro`),
  UNIQUE KEY `uq_juez_cedula` (`cedula`),
  CONSTRAINT `fk_juez_disciplina` FOREIGN KEY (`id_disciplina`)
    REFERENCES `disciplina` (`id_disciplina`),
  CONSTRAINT `chk_juez_tipo` CHECK (`tipo` IN ('INTERNO','EXTERNO'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =====================================================================
--  3. INSCRIPCION
-- =====================================================================

-- 10. registro_delegacion   (depende de: carrera, competencia, estudiante)
CREATE TABLE `registro_delegacion` (
  `id_registro_delegacion` INT NOT NULL AUTO_INCREMENT,
  `fecha_registro`         DATE NOT NULL,
  `id_carrera`             INT NOT NULL,
  `id_competencia`         INT NOT NULL,
  `id_delegado`            INT NOT NULL,
  PRIMARY KEY (`id_registro_delegacion`),
  UNIQUE KEY `uq_registro` (`id_carrera`,`id_competencia`),
  CONSTRAINT `fk_registro_carrera` FOREIGN KEY (`id_carrera`)
    REFERENCES `carrera` (`id_carrera`),
  CONSTRAINT `fk_registro_competencia` FOREIGN KEY (`id_competencia`)
    REFERENCES `competencia` (`id_competencia`),
  CONSTRAINT `fk_registro_delegado` FOREIGN KEY (`id_delegado`)
    REFERENCES `estudiante` (`id_estudiante`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 11. nomina_deportista   (depende de: registro_delegacion, estudiante)
CREATE TABLE `nomina_deportista` (
  `id_nomina_deportista`   INT NOT NULL AUTO_INCREMENT,
  `id_registro_delegacion` INT NOT NULL,
  `id_estudiante`          INT NOT NULL,
  `monto`                  DECIMAL(6,2) NOT NULL DEFAULT 2.00,
  `pagado`                 TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_nomina_deportista`),
  UNIQUE KEY `uq_nomina` (`id_registro_delegacion`,`id_estudiante`),
  CONSTRAINT `fk_nomina_registro` FOREIGN KEY (`id_registro_delegacion`)
    REFERENCES `registro_delegacion` (`id_registro_delegacion`),
  CONSTRAINT `fk_nomina_estudiante` FOREIGN KEY (`id_estudiante`)
    REFERENCES `estudiante` (`id_estudiante`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =====================================================================
--  4. ESTRUCTURA DEL TORNEO
-- =====================================================================

-- 12. fase_grupo   (depende de: competencia, disciplina_categoria)
CREATE TABLE `fase_grupo` (
  `id_fase_grupo`           INT NOT NULL AUTO_INCREMENT,
  `id_competencia`          INT NOT NULL,
  `id_disciplina_categoria` INT NOT NULL,
  `fase`                    VARCHAR(15) NOT NULL,
  `nombre`                  VARCHAR(30) NOT NULL,
  `orden`                   INT NOT NULL DEFAULT 1,
  PRIMARY KEY (`id_fase_grupo`),
  UNIQUE KEY `uq_fase` (`id_competencia`,`id_disciplina_categoria`,`nombre`),
  CONSTRAINT `fk_fase_competencia` FOREIGN KEY (`id_competencia`)
    REFERENCES `competencia` (`id_competencia`),
  CONSTRAINT `fk_fase_discat` FOREIGN KEY (`id_disciplina_categoria`)
    REFERENCES `disciplina_categoria` (`id_disciplina_categoria`),
  CONSTRAINT `chk_fase` CHECK
    (`fase` IN ('GRUPOS','CUARTOS','SEMIFINAL','FINAL','SERIE','RONDA'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 13. equipo   (depende de: registro_delegacion, disciplina_categoria, fase_grupo)
CREATE TABLE `equipo` (
  `id_equipo`               INT NOT NULL AUTO_INCREMENT,
  `nombre`                  VARCHAR(75) NOT NULL,
  `id_registro_delegacion`  INT NOT NULL,
  `id_disciplina_categoria` INT NOT NULL,
  `id_fase_grupo`           INT DEFAULT NULL,   -- se asigna en el sorteo
  PRIMARY KEY (`id_equipo`),
  UNIQUE KEY `uq_equipo` (`id_registro_delegacion`,`id_disciplina_categoria`,`nombre`),
  CONSTRAINT `fk_equipo_registro` FOREIGN KEY (`id_registro_delegacion`)
    REFERENCES `registro_delegacion` (`id_registro_delegacion`),
  CONSTRAINT `fk_equipo_discat` FOREIGN KEY (`id_disciplina_categoria`)
    REFERENCES `disciplina_categoria` (`id_disciplina_categoria`),
  CONSTRAINT `fk_equipo_fase` FOREIGN KEY (`id_fase_grupo`)
    REFERENCES `fase_grupo` (`id_fase_grupo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 14. plantilla_equipo   (depende de: equipo, nomina_deportista)
CREATE TABLE `plantilla_equipo` (
  `id_plantilla_equipo`  INT NOT NULL AUTO_INCREMENT,
  `id_equipo`            INT NOT NULL,
  `id_nomina_deportista` INT NOT NULL,
  `numero_camiseta`      INT DEFAULT NULL,
  `es_capitan`           TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_plantilla_equipo`),
  UNIQUE KEY `uq_plantilla` (`id_equipo`,`id_nomina_deportista`),
  UNIQUE KEY `uq_plantilla_camiseta` (`id_equipo`,`numero_camiseta`),
  CONSTRAINT `fk_plantilla_equipo` FOREIGN KEY (`id_equipo`)
    REFERENCES `equipo` (`id_equipo`) ON DELETE CASCADE,
  CONSTRAINT `fk_plantilla_nomina` FOREIGN KEY (`id_nomina_deportista`)
    REFERENCES `nomina_deportista` (`id_nomina_deportista`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 15. inscripcion_prueba   (depende de: nomina_deportista, disciplina_categoria)
--     Atletismo cobra 2 dolares por participante Y por cada prueba, de ahi
--     que monto y pagado tambien vivan aqui y no solo en la nomina.
CREATE TABLE `inscripcion_prueba` (
  `id_inscripcion_prueba`   INT NOT NULL AUTO_INCREMENT,
  `id_nomina_deportista`    INT NOT NULL,
  `id_disciplina_categoria` INT NOT NULL,
  `fecha_inscripcion`       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `monto`                   DECIMAL(6,2) NOT NULL DEFAULT 2.00,
  `pagado`                  TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_inscripcion_prueba`),
  UNIQUE KEY `uq_inscripcion_prueba` (`id_nomina_deportista`,`id_disciplina_categoria`),
  CONSTRAINT `fk_inscprueba_nomina` FOREIGN KEY (`id_nomina_deportista`)
    REFERENCES `nomina_deportista` (`id_nomina_deportista`),
  CONSTRAINT `fk_inscprueba_discat` FOREIGN KEY (`id_disciplina_categoria`)
    REFERENCES `disciplina_categoria` (`id_disciplina_categoria`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =====================================================================
--  5. RESULTADOS
-- =====================================================================

-- 16. encuentro   (depende de: fase_grupo, escenario, juez_arbitro, equipo)
--     Partidos entre DOS EQUIPOS: baloncesto, ecuavoley y futbol 9.
CREATE TABLE `encuentro` (
  `id_encuentro`        INT NOT NULL AUTO_INCREMENT,
  `id_fase_grupo`       INT NOT NULL,
  `id_escenario`        INT DEFAULT NULL,
  `id_juez_arbitro`     INT DEFAULT NULL,
  `fecha`               DATE NOT NULL,
  `hora`                TIME DEFAULT NULL,
  `id_equipo_local`     INT NOT NULL,
  `id_equipo_visitante` INT NOT NULL,
  `puntaje_local`       INT DEFAULT NULL,
  `puntaje_visitante`   INT DEFAULT NULL,
  `id_equipo_ganador`   INT DEFAULT NULL,   -- NULL = no jugado o empate
  `walkover`            TINYINT(1) NOT NULL DEFAULT 0,
  `estado`              VARCHAR(12) NOT NULL DEFAULT 'PROGRAMADO',
  PRIMARY KEY (`id_encuentro`),
  CONSTRAINT `fk_encuentro_fase` FOREIGN KEY (`id_fase_grupo`)
    REFERENCES `fase_grupo` (`id_fase_grupo`),
  CONSTRAINT `fk_encuentro_escenario` FOREIGN KEY (`id_escenario`)
    REFERENCES `escenario` (`id_escenario`),
  CONSTRAINT `fk_encuentro_juez` FOREIGN KEY (`id_juez_arbitro`)
    REFERENCES `juez_arbitro` (`id_juez_arbitro`),
  CONSTRAINT `fk_encuentro_local` FOREIGN KEY (`id_equipo_local`)
    REFERENCES `equipo` (`id_equipo`),
  CONSTRAINT `fk_encuentro_visitante` FOREIGN KEY (`id_equipo_visitante`)
    REFERENCES `equipo` (`id_equipo`),
  CONSTRAINT `fk_encuentro_ganador` FOREIGN KEY (`id_equipo_ganador`)
    REFERENCES `equipo` (`id_equipo`),
  CONSTRAINT `chk_encuentro_estado` CHECK (`estado` IN ('PROGRAMADO','JUGADO','SUSPENDIDO')),
  CONSTRAINT `chk_encuentro_rivales` CHECK (`id_equipo_local` <> `id_equipo_visitante`),
  CONSTRAINT `chk_encuentro_ganador` CHECK
    (`id_equipo_ganador` IS NULL OR `id_equipo_ganador` IN (`id_equipo_local`,`id_equipo_visitante`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 17. encuentro_individual   (depende de: fase_grupo, escenario, juez_arbitro, inscripcion_prueba)
--     TABLA NUEVA. Enfrentamientos UNO CONTRA UNO:
--       - ajedrez: las 5 rondas del sistema suizo; el puntaje es 1, 0.5 o 0
--       - tenis de mesa: los cruces del cuadro de eliminacion simple
CREATE TABLE `encuentro_individual` (
  `id_encuentro_individual`  INT NOT NULL AUTO_INCREMENT,
  `id_fase_grupo`            INT NOT NULL,
  `id_escenario`             INT DEFAULT NULL,
  `id_juez_arbitro`          INT DEFAULT NULL,
  `ronda`                    INT DEFAULT NULL,   -- numero de ronda del suizo
  `mesa_tablero`             INT DEFAULT NULL,   -- mesa o tablero asignado
  `fecha`                    DATE NOT NULL,
  `hora`                     TIME DEFAULT NULL,
  `id_inscripcion_a`         INT NOT NULL,
  `id_inscripcion_b`         INT NOT NULL,
  `puntaje_a`                DECIMAL(3,1) DEFAULT NULL,
  `puntaje_b`                DECIMAL(3,1) DEFAULT NULL,
  `id_inscripcion_ganadora`  INT DEFAULT NULL,   -- NULL = no jugado o tablas
  `tablas`                   TINYINT(1) NOT NULL DEFAULT 0,   -- empate en ajedrez
  `walkover`                 TINYINT(1) NOT NULL DEFAULT 0,
  `estado`                   VARCHAR(12) NOT NULL DEFAULT 'PROGRAMADO',
  PRIMARY KEY (`id_encuentro_individual`),
  UNIQUE KEY `uq_encind_a` (`id_fase_grupo`,`ronda`,`id_inscripcion_a`),
  UNIQUE KEY `uq_encind_b` (`id_fase_grupo`,`ronda`,`id_inscripcion_b`),
  CONSTRAINT `fk_encind_fase` FOREIGN KEY (`id_fase_grupo`)
    REFERENCES `fase_grupo` (`id_fase_grupo`),
  CONSTRAINT `fk_encind_escenario` FOREIGN KEY (`id_escenario`)
    REFERENCES `escenario` (`id_escenario`),
  CONSTRAINT `fk_encind_juez` FOREIGN KEY (`id_juez_arbitro`)
    REFERENCES `juez_arbitro` (`id_juez_arbitro`),
  CONSTRAINT `fk_encind_a` FOREIGN KEY (`id_inscripcion_a`)
    REFERENCES `inscripcion_prueba` (`id_inscripcion_prueba`),
  CONSTRAINT `fk_encind_b` FOREIGN KEY (`id_inscripcion_b`)
    REFERENCES `inscripcion_prueba` (`id_inscripcion_prueba`),
  CONSTRAINT `fk_encind_ganadora` FOREIGN KEY (`id_inscripcion_ganadora`)
    REFERENCES `inscripcion_prueba` (`id_inscripcion_prueba`),
  CONSTRAINT `chk_encind_estado` CHECK (`estado` IN ('PROGRAMADO','JUGADO','SUSPENDIDO')),
  CONSTRAINT `chk_encind_rivales` CHECK (`id_inscripcion_a` <> `id_inscripcion_b`),
  CONSTRAINT `chk_encind_ganadora` CHECK
    (`id_inscripcion_ganadora` IS NULL
     OR `id_inscripcion_ganadora` IN (`id_inscripcion_a`,`id_inscripcion_b`)),
  CONSTRAINT `chk_encind_tablas` CHECK
    (`tablas` = 0 OR `id_inscripcion_ganadora` IS NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 18. resultado_prueba_individual   (depende de: inscripcion_prueba, equipo, fase_grupo, juez_arbitro)
--     Tiempos, distancias y puntos. Acepta el resultado de UN DEPORTISTA
--     (id_inscripcion_prueba) o de UN EQUIPO (id_equipo), para los relevos 4x100.
CREATE TABLE `resultado_prueba_individual` (
  `id_resultado`          INT NOT NULL AUTO_INCREMENT,
  `id_inscripcion_prueba` INT DEFAULT NULL,
  `id_equipo`             INT DEFAULT NULL,   -- relevos
  `id_fase_grupo`         INT NOT NULL,
  `id_juez_arbitro`       INT DEFAULT NULL,
  `intento`               INT NOT NULL DEFAULT 1,
  `carril`                INT DEFAULT NULL,
  `marca`                 DECIMAL(8,2) DEFAULT NULL,
  `unidad`                VARCHAR(10) DEFAULT NULL,
  `posicion`              INT DEFAULT NULL,
  `descalificado`         TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_resultado`),
  UNIQUE KEY `uq_resultado_atleta` (`id_inscripcion_prueba`,`id_fase_grupo`,`intento`),
  UNIQUE KEY `uq_resultado_equipo` (`id_equipo`,`id_fase_grupo`,`intento`),
  CONSTRAINT `fk_resultado_inscripcion` FOREIGN KEY (`id_inscripcion_prueba`)
    REFERENCES `inscripcion_prueba` (`id_inscripcion_prueba`),
  CONSTRAINT `fk_resultado_equipo` FOREIGN KEY (`id_equipo`)
    REFERENCES `equipo` (`id_equipo`),
  CONSTRAINT `fk_resultado_fase` FOREIGN KEY (`id_fase_grupo`)
    REFERENCES `fase_grupo` (`id_fase_grupo`),
  CONSTRAINT `fk_resultado_juez` FOREIGN KEY (`id_juez_arbitro`)
    REFERENCES `juez_arbitro` (`id_juez_arbitro`),
  CONSTRAINT `chk_resultado_unidad` CHECK (`unidad` IN ('SEGUNDOS','METROS','PUNTOS')),
  -- o es de un atleta o es de un equipo, nunca de los dos ni de ninguno
  CONSTRAINT `chk_resultado_dueno` CHECK
    ((`id_inscripcion_prueba` IS NULL) <> (`id_equipo` IS NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 19. sancion_deportiva   (depende de: encuentro, nomina_deportista, juez_arbitro)
CREATE TABLE `sancion_deportiva` (
  `id_sancion`           INT NOT NULL AUTO_INCREMENT,
  `id_encuentro`         INT NOT NULL,
  `id_nomina_deportista` INT NOT NULL,
  `id_juez_arbitro`      INT DEFAULT NULL,
  `tipo`                 VARCHAR(15) NOT NULL,
  `multa`                DECIMAL(6,2) NOT NULL DEFAULT 0.00,
  `partidos_suspension`  INT NOT NULL DEFAULT 0,
  `pagada`               TINYINT(1) NOT NULL DEFAULT 0,
  `descripcion`          VARCHAR(200) DEFAULT NULL,
  PRIMARY KEY (`id_sancion`),
  CONSTRAINT `fk_sancion_encuentro` FOREIGN KEY (`id_encuentro`)
    REFERENCES `encuentro` (`id_encuentro`),
  CONSTRAINT `fk_sancion_nomina` FOREIGN KEY (`id_nomina_deportista`)
    REFERENCES `nomina_deportista` (`id_nomina_deportista`),
  CONSTRAINT `fk_sancion_juez` FOREIGN KEY (`id_juez_arbitro`)
    REFERENCES `juez_arbitro` (`id_juez_arbitro`),
  CONSTRAINT `chk_sancion_tipo` CHECK (`tipo` IN ('AMARILLA','ROJA','DESCALIFICACION'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 20. premiacion   (depende de: competencia, disciplina_categoria, equipo, inscripcion_prueba)
CREATE TABLE `premiacion` (
  `id_premiacion`           INT NOT NULL AUTO_INCREMENT,
  `id_competencia`          INT NOT NULL,
  `id_disciplina_categoria` INT NOT NULL,
  `posicion`                INT NOT NULL,
  `tipo_premio`             VARCHAR(30) NOT NULL,
  `id_equipo`               INT DEFAULT NULL,
  `id_inscripcion_prueba`   INT DEFAULT NULL,
  PRIMARY KEY (`id_premiacion`),
  UNIQUE KEY `uq_premiacion` (`id_competencia`,`id_disciplina_categoria`,`posicion`),
  CONSTRAINT `fk_premio_competencia` FOREIGN KEY (`id_competencia`)
    REFERENCES `competencia` (`id_competencia`),
  CONSTRAINT `fk_premio_discat` FOREIGN KEY (`id_disciplina_categoria`)
    REFERENCES `disciplina_categoria` (`id_disciplina_categoria`),
  CONSTRAINT `fk_premio_equipo` FOREIGN KEY (`id_equipo`)
    REFERENCES `equipo` (`id_equipo`),
  CONSTRAINT `fk_premio_inscripcion` FOREIGN KEY (`id_inscripcion_prueba`)
    REFERENCES `inscripcion_prueba` (`id_inscripcion_prueba`),
  CONSTRAINT `chk_premio_posicion` CHECK (`posicion` BETWEEN 1 AND 3),
  CONSTRAINT `chk_premio_dueno` CHECK
    ((`id_equipo` IS NULL) <> (`id_inscripcion_prueba` IS NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =====================================================================
--  6. PRESUPUESTO   (tablas nuevas)
--     El informe trae una tabla de presupuesto en cada una de las 6 fichas
--     y un consolidado al final.
-- =====================================================================

-- 21. presupuesto   (depende de: competencia, disciplina)
CREATE TABLE `presupuesto` (
  `id_presupuesto` INT NOT NULL AUTO_INCREMENT,
  `id_competencia` INT NOT NULL,
  `id_disciplina`  INT NOT NULL,
  `valor_total`    DECIMAL(10,2) NOT NULL DEFAULT 0.00,  -- lo calculan los triggers
  PRIMARY KEY (`id_presupuesto`),
  UNIQUE KEY `uq_presupuesto` (`id_competencia`,`id_disciplina`),
  CONSTRAINT `fk_presupuesto_competencia` FOREIGN KEY (`id_competencia`)
    REFERENCES `competencia` (`id_competencia`),
  CONSTRAINT `fk_presupuesto_disciplina` FOREIGN KEY (`id_disciplina`)
    REFERENCES `disciplina` (`id_disciplina`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 22. presupuesto_detalle   (depende de: presupuesto)
CREATE TABLE `presupuesto_detalle` (
  `id_presupuesto_detalle` INT NOT NULL AUTO_INCREMENT,
  `id_presupuesto`         INT NOT NULL,
  `concepto`               VARCHAR(75) NOT NULL,   -- Medallas, Trofeos, Canecas de pintura
  `cantidad`               INT NOT NULL,
  `valor_unitario`         DECIMAL(10,2) NOT NULL,
  `subtotal`               DECIMAL(12,2) AS (`cantidad` * `valor_unitario`) STORED,
  PRIMARY KEY (`id_presupuesto_detalle`),
  UNIQUE KEY `uq_presupuesto_detalle` (`id_presupuesto`,`concepto`),
  CONSTRAINT `fk_detalle_presupuesto` FOREIGN KEY (`id_presupuesto`)
    REFERENCES `presupuesto` (`id_presupuesto`) ON DELETE CASCADE,
  CONSTRAINT `chk_detalle_cantidad` CHECK (`cantidad` > 0),
  CONSTRAINT `chk_detalle_valor`    CHECK (`valor_unitario` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;