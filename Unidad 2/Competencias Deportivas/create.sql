USE db_competencias_deportivas;

 
CREATE TABLE disciplina (
    id_disciplina INT PRIMARY KEY AUTO_INCREMENT,
    nombre        VARCHAR(75) NOT NULL UNIQUE,
    modalidad     VARCHAR(20) NOT NULL CHECK (modalidad IN ('INDIVIDUAL','CONJUNTO')),
    reglamento    VARCHAR(60),                            -- FIBA, FIDE...
    min_jugadores INT,                                    -- 8 baloncesto, 9 fútbol
    max_jugadores INT,                                    -- 12 baloncesto, 18 fútbol
    CHECK (max_jugadores IS NULL OR min_jugadores IS NULL OR max_jugadores >= min_jugadores)
);
 
    
CREATE TABLE disciplina_categoria (
    id_disciplina_categoria INT PRIMARY KEY AUTO_INCREMENT,
    id_disciplina           INT NOT NULL,
    id_rama                 INT NOT NULL,
    nombre                  VARCHAR(75) NOT NULL,         -- nombre de la prueba
    UNIQUE (id_disciplina, id_rama, nombre),
    FOREIGN KEY (id_disciplina) REFERENCES disciplina(id_disciplina),
    FOREIGN KEY (id_rama)       REFERENCES rama(id_rama)
);
 
CREATE TABLE escenario (
    id_escenario INT PRIMARY KEY AUTO_INCREMENT,
    nombre       VARCHAR(100) NOT NULL UNIQUE,
    ubicacion    VARCHAR(150),
    capacidad    INT
);
 
CREATE TABLE juez_arbitro (
    id_juez_arbitro INT PRIMARY KEY AUTO_INCREMENT,
    cedula          VARCHAR(10) NOT NULL UNIQUE,
    nombres         VARCHAR(80) NOT NULL,
    apellidos       VARCHAR(80) NOT NULL,
    tipo            VARCHAR(10) NOT NULL CHECK (tipo IN ('INTERNO','EXTERNO')),
    id_disciplina   INT NULL,                             -- disciplina en la que arbitra
    FOREIGN KEY (id_disciplina) REFERENCES disciplina(id_disciplina)
);
 
-- ---------------------------------------------------------------------
-- 2. INSCRIPCIÓN
-- ---------------------------------------------------------------------
CREATE TABLE registro_delegacion (
    id_registro_delegacion INT PRIMARY KEY AUTO_INCREMENT,
    fecha_registro         DATE NOT NULL,
    id_carrera             INT NOT NULL,
    id_competencia         INT NOT NULL,
    id_delegado            INT NOT NULL,                  -- estudiante responsable
    UNIQUE (id_carrera, id_competencia),
    FOREIGN KEY (id_carrera)     REFERENCES carrera(id_carrera),          -- <-- EXISTENTE
    FOREIGN KEY (id_competencia) REFERENCES competencia(id_competencia),  -- <-- EXISTENTE
    FOREIGN KEY (id_delegado)    REFERENCES estudiante(id_estudiante)     -- <-- EXISTENTE
);
 
CREATE TABLE nomina_deportista (
    id_nomina_deportista   INT PRIMARY KEY AUTO_INCREMENT,
    id_registro_delegacion INT NOT NULL,
    id_estudiante          INT NOT NULL,
    monto                  DECIMAL(6,2) NOT NULL DEFAULT 2.00,
    pagado                 BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (id_registro_delegacion, id_estudiante),
    FOREIGN KEY (id_registro_delegacion) REFERENCES registro_delegacion(id_registro_delegacion),
    FOREIGN KEY (id_estudiante)          REFERENCES estudiante(id_estudiante)  -- <-- EXISTENTE
);
 
-- ---------------------------------------------------------------------
-- 3. ESTRUCTURA DEL TORNEO
-- ---------------------------------------------------------------------
-- Fase o grupo: "Grupo A", "Semifinal", "Final", "Serie 1", "Ronda 3"
CREATE TABLE fase_grupo (
    id_fase_grupo           INT PRIMARY KEY AUTO_INCREMENT,
    id_competencia          INT NOT NULL,
    id_disciplina_categoria INT NOT NULL,
    fase                    VARCHAR(15) NOT NULL
                            CHECK (fase IN ('GRUPOS','CUARTOS','SEMIFINAL','FINAL','SERIE','RONDA')),
    nombre                  VARCHAR(30) NOT NULL,         -- A, B, Semifinal 1...
    orden                   INT NOT NULL DEFAULT 1,
    UNIQUE (id_competencia, id_disciplina_categoria, nombre),
    FOREIGN KEY (id_competencia)          REFERENCES competencia(id_competencia),  -- <-- EXISTENTE
    FOREIGN KEY (id_disciplina_categoria) REFERENCES disciplina_categoria(id_disciplina_categoria)
);
 
-- Equipo de una carrera en una disciplina-rama (deportes de conjunto y relevos)
CREATE TABLE equipo (
    id_equipo               INT PRIMARY KEY AUTO_INCREMENT,
    nombre                  VARCHAR(75) NOT NULL,
    id_registro_delegacion  INT NOT NULL,
    id_disciplina_categoria INT NOT NULL,
    id_fase_grupo           INT NULL,                     -- grupo asignado en el sorteo
    UNIQUE (id_registro_delegacion, id_disciplina_categoria, nombre),
    FOREIGN KEY (id_registro_delegacion)  REFERENCES registro_delegacion(id_registro_delegacion),
    FOREIGN KEY (id_disciplina_categoria) REFERENCES disciplina_categoria(id_disciplina_categoria),
    FOREIGN KEY (id_fase_grupo)           REFERENCES fase_grupo(id_fase_grupo)
);
 
-- Jugadores de cada equipo (salen de la nómina)
CREATE TABLE plantilla_equipo (
    id_plantilla_equipo  INT PRIMARY KEY AUTO_INCREMENT,
    id_equipo            INT NOT NULL,
    id_nomina_deportista INT NOT NULL,
    numero_camiseta      INT,
    es_capitan           BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (id_equipo, id_nomina_deportista),
    UNIQUE (id_equipo, numero_camiseta),
    FOREIGN KEY (id_equipo)            REFERENCES equipo(id_equipo) ON DELETE CASCADE,
    FOREIGN KEY (id_nomina_deportista) REFERENCES nomina_deportista(id_nomina_deportista)
);
 
-- Inscripción a pruebas individuales (atletismo, ajedrez, tenis de mesa)
CREATE TABLE inscripcion_prueba (
    id_inscripcion_prueba   INT PRIMARY KEY AUTO_INCREMENT,
    id_nomina_deportista    INT NOT NULL,
    id_disciplina_categoria INT NOT NULL,
    fecha_inscripcion       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (id_nomina_deportista, id_disciplina_categoria),
    FOREIGN KEY (id_nomina_deportista)    REFERENCES nomina_deportista(id_nomina_deportista),
    FOREIGN KEY (id_disciplina_categoria) REFERENCES disciplina_categoria(id_disciplina_categoria)
);
 
-- ---------------------------------------------------------------------
-- 4. RESULTADOS
-- ---------------------------------------------------------------------
-- Partido entre dos equipos
CREATE TABLE encuentro (
    id_encuentro        INT PRIMARY KEY AUTO_INCREMENT,
    id_fase_grupo       INT NOT NULL,
    id_escenario        INT NULL,
    id_juez_arbitro     INT NULL,
    fecha               DATE NOT NULL,
    hora                TIME,
    id_equipo_local     INT NOT NULL,
    id_equipo_visitante INT NOT NULL,
    puntaje_local       INT NULL,
    puntaje_visitante   INT NULL,
    id_equipo_ganador   INT NULL,                         -- NULL = no jugado o empate
    walkover            BOOLEAN NOT NULL DEFAULT FALSE,   -- no se presentó a los 10 min
    estado              VARCHAR(12) NOT NULL DEFAULT 'PROGRAMADO'
                        CHECK (estado IN ('PROGRAMADO','JUGADO','SUSPENDIDO')),
    CHECK (id_equipo_local <> id_equipo_visitante),
    CHECK (id_equipo_ganador IS NULL OR id_equipo_ganador IN (id_equipo_local, id_equipo_visitante)),
    FOREIGN KEY (id_fase_grupo)       REFERENCES fase_grupo(id_fase_grupo),
    FOREIGN KEY (id_escenario)        REFERENCES escenario(id_escenario),
    FOREIGN KEY (id_juez_arbitro)     REFERENCES juez_arbitro(id_juez_arbitro),
    FOREIGN KEY (id_equipo_local)     REFERENCES equipo(id_equipo),
    FOREIGN KEY (id_equipo_visitante) REFERENCES equipo(id_equipo),
    FOREIGN KEY (id_equipo_ganador)   REFERENCES equipo(id_equipo)
);
 
-- Resultado de cada deportista en una prueba individual (tiempo, distancia o puntos)
CREATE TABLE resultado_prueba_individual (
    id_resultado          INT PRIMARY KEY AUTO_INCREMENT,
    id_inscripcion_prueba INT NOT NULL,
    id_fase_grupo         INT NOT NULL,                   -- serie, ronda o final
    id_juez_arbitro       INT NULL,
    intento               INT NOT NULL DEFAULT 1,
    marca                 DECIMAL(8,2) NULL,              -- segundos, metros o puntos
    unidad                VARCHAR(10) NULL CHECK (unidad IN ('SEGUNDOS','METROS','PUNTOS')),
    posicion              INT NULL,
    descalificado         BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (id_inscripcion_prueba, id_fase_grupo, intento),
    FOREIGN KEY (id_inscripcion_prueba) REFERENCES inscripcion_prueba(id_inscripcion_prueba),
    FOREIGN KEY (id_fase_grupo)         REFERENCES fase_grupo(id_fase_grupo),
    FOREIGN KEY (id_juez_arbitro)       REFERENCES juez_arbitro(id_juez_arbitro)
);
 
CREATE TABLE sancion_deportiva (
    id_sancion           INT PRIMARY KEY AUTO_INCREMENT,
    id_encuentro         INT NOT NULL,
    id_nomina_deportista INT NOT NULL,
    id_juez_arbitro      INT NULL,
    tipo                 VARCHAR(15) NOT NULL CHECK (tipo IN ('AMARILLA','ROJA','DESCALIFICACION')),
    multa                DECIMAL(6,2) NOT NULL DEFAULT 0,
    partidos_suspension  INT NOT NULL DEFAULT 0,
    pagada               BOOLEAN NOT NULL DEFAULT FALSE,
    descripcion          VARCHAR(200),
    FOREIGN KEY (id_encuentro)         REFERENCES encuentro(id_encuentro),
    FOREIGN KEY (id_nomina_deportista) REFERENCES nomina_deportista(id_nomina_deportista),
    FOREIGN KEY (id_juez_arbitro)      REFERENCES juez_arbitro(id_juez_arbitro)
);
 

CREATE TABLE premiacion (
    id_premiacion           INT PRIMARY KEY AUTO_INCREMENT,
    id_competencia          INT NOT NULL,
    id_disciplina_categoria INT NOT NULL,
    posicion                INT NOT NULL CHECK (posicion BETWEEN 1 AND 3),
    tipo_premio             VARCHAR(30) NOT NULL,         -- Trofeo, Medalla de oro/plata/bronce
    id_equipo               INT NULL,
    id_inscripcion_prueba   INT NULL,
    UNIQUE (id_competencia, id_disciplina_categoria, posicion),
    CHECK ((id_equipo IS NULL) <> (id_inscripcion_prueba IS NULL)),   -- exactamente uno de los dos
    FOREIGN KEY (id_competencia)          REFERENCES competencia(id_competencia),  -- <-- EXISTENTE
    FOREIGN KEY (id_disciplina_categoria) REFERENCES disciplina_categoria(id_disciplina_categoria),
    FOREIGN KEY (id_equipo)               REFERENCES equipo(id_equipo),
    FOREIGN KEY (id_inscripcion_prueba)   REFERENCES inscripcion_prueba(id_inscripcion_prueba)
);