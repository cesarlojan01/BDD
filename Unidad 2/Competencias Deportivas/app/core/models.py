# Modelos de db_competencias_deportivas (MariaDB).
#
# Generados con `inspectdb` a partir de create.sql y ajustados a mano:
#   * TINYINT(1)            -> BooleanField
#   * DEFAULT de la columna -> default= del campo (mismo valor que en el SQL)
#   * CHECK ... IN (...)    -> choices= (los formularios no aceptan otros valores)
#   * columna calculada     -> GeneratedField (Django no intenta escribirla)
#
# Todas las tablas son managed = False: la estructura la manda create.sql,
# Django nunca crea, altera ni borra estas tablas.
from decimal import Decimal

from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.utils import timezone


# ---------------------------------------------------------------------
#  Opciones (reflejan los CHECK de create.sql)
# ---------------------------------------------------------------------
GENERO_CHOICES = [('M', 'Masculino'), ('F', 'Femenino')]

MODALIDAD_CHOICES = [('INDIVIDUAL', 'Individual'), ('CONJUNTO', 'Conjunto')]

UNIDAD_CHOICES = [('SEGUNDOS', 'Segundos'), ('METROS', 'Metros'), ('PUNTOS', 'Puntos')]

TIPO_JUEZ_CHOICES = [('INTERNO', 'Interno'), ('EXTERNO', 'Externo')]

FASE_CHOICES = [
    ('GRUPOS', 'Grupos'),
    ('CUARTOS', 'Cuartos'),
    ('SEMIFINAL', 'Semifinal'),
    ('FINAL', 'Final'),
    ('SERIE', 'Serie'),
    ('RONDA', 'Ronda'),
]

ESTADO_ENCUENTRO_CHOICES = [
    ('PROGRAMADO', 'Programado'),
    ('JUGADO', 'Jugado'),
    ('SUSPENDIDO', 'Suspendido'),
]

TIPO_SANCION_CHOICES = [
    ('AMARILLA', 'Amarilla'),
    ('ROJA', 'Roja'),
    ('DESCALIFICACION', 'Descalificación'),
]


# =====================================================================
#  1. ESTRUCTURA UNIVERSITARIA
# =====================================================================
class Facultad(models.Model):
    id_facultad = models.AutoField(primary_key=True)
    nombre = models.CharField(max_length=150)
    siglas = models.CharField(unique=True, max_length=10)

    class Meta:
        managed = False
        db_table = 'facultad'
        verbose_name_plural = 'facultades'

    def __str__(self):
        return f'{self.siglas} - {self.nombre}'


class Carrera(models.Model):
    id_carrera = models.AutoField(primary_key=True)
    nombre = models.CharField(unique=True, max_length=120)
    id_facultad = models.ForeignKey(Facultad, models.DO_NOTHING, db_column='id_facultad')

    class Meta:
        managed = False
        db_table = 'carrera'

    def __str__(self):
        return self.nombre


class Estudiante(models.Model):
    id_estudiante = models.AutoField(primary_key=True)
    cedula = models.CharField(unique=True, max_length=10)
    nombres = models.CharField(max_length=80)
    apellidos = models.CharField(max_length=80)
    genero = models.CharField(max_length=1, choices=GENERO_CHOICES)
    fecha_nacimiento = models.DateField()
    correo_institucional = models.CharField(unique=True, max_length=100, blank=True, null=True)
    id_carrera = models.ForeignKey(Carrera, models.DO_NOTHING, db_column='id_carrera')

    class Meta:
        managed = False
        db_table = 'estudiante'

    def __str__(self):
        return f'{self.apellidos} {self.nombres}'


# =====================================================================
#  2. CATALOGOS DEL CAMPEONATO
# =====================================================================
class Competencia(models.Model):
    id_competencia = models.AutoField(primary_key=True)
    nombre = models.CharField(max_length=150)
    fecha_inicio = models.DateField()
    fecha_fin = models.DateField()
    fecha_inscripcion_inicio = models.DateTimeField()
    fecha_inscripcion_final = models.DateTimeField()
    cuota_inscripcion = models.DecimalField(max_digits=6, decimal_places=2, default=Decimal('2.00'))

    class Meta:
        managed = False
        db_table = 'competencia'

    def __str__(self):
        return self.nombre


class Rama(models.Model):
    id_rama = models.AutoField(primary_key=True)
    nombre = models.CharField(unique=True, max_length=30)
    genero = models.CharField(max_length=1, choices=GENERO_CHOICES, blank=True, null=True)  # NULL = mixta

    class Meta:
        managed = False
        db_table = 'rama'

    def __str__(self):
        return self.nombre


class Disciplina(models.Model):
    id_disciplina = models.AutoField(primary_key=True)
    nombre = models.CharField(unique=True, max_length=75)
    modalidad = models.CharField(max_length=20, choices=MODALIDAD_CHOICES)
    reglamento = models.CharField(max_length=60, blank=True, null=True)
    min_jugadores = models.IntegerField(blank=True, null=True)
    max_jugadores = models.IntegerField(blank=True, null=True)
    min_en_cancha = models.IntegerField(blank=True, null=True)
    tolerancia_minutos = models.IntegerField(default=10)
    puntos_victoria = models.DecimalField(max_digits=3, decimal_places=1, default=Decimal('2.0'))
    puntos_empate = models.DecimalField(max_digits=3, decimal_places=1, default=Decimal('0.0'))
    puntos_derrota = models.DecimalField(max_digits=3, decimal_places=1, default=Decimal('0.0'))

    class Meta:
        managed = False
        db_table = 'disciplina'

    def __str__(self):
        return self.nombre


class DisciplinaCategoria(models.Model):
    id_disciplina_categoria = models.AutoField(primary_key=True)
    id_disciplina = models.ForeignKey(Disciplina, models.DO_NOTHING, db_column='id_disciplina')
    id_rama = models.ForeignKey(Rama, models.DO_NOTHING, db_column='id_rama')
    nombre = models.CharField(max_length=75)
    unidad = models.CharField(max_length=10, choices=UNIDAD_CHOICES, blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'disciplina_categoria'
        unique_together = (('id_disciplina', 'id_rama', 'nombre'),)
        verbose_name = 'disciplina categoría'
        verbose_name_plural = 'disciplinas categorías'

    def __str__(self):
        return f'{self.nombre} ({self.id_rama})'


class Escenario(models.Model):
    id_escenario = models.AutoField(primary_key=True)
    nombre = models.CharField(unique=True, max_length=100)
    ubicacion = models.CharField(max_length=150, blank=True, null=True)
    capacidad = models.IntegerField(blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'escenario'

    def __str__(self):
        return self.nombre


class JuezArbitro(models.Model):
    id_juez_arbitro = models.AutoField(primary_key=True)
    cedula = models.CharField(unique=True, max_length=10)
    nombres = models.CharField(max_length=80)
    apellidos = models.CharField(max_length=80)
    tipo = models.CharField(max_length=10, choices=TIPO_JUEZ_CHOICES)
    id_disciplina = models.ForeignKey(Disciplina, models.DO_NOTHING, db_column='id_disciplina', blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'juez_arbitro'
        verbose_name = 'juez / árbitro'
        verbose_name_plural = 'jueces / árbitros'

    def __str__(self):
        return f'{self.apellidos} {self.nombres}'


# =====================================================================
#  3. INSCRIPCION
# =====================================================================
class RegistroDelegacion(models.Model):
    id_registro_delegacion = models.AutoField(primary_key=True)
    fecha_registro = models.DateField()
    id_carrera = models.ForeignKey(Carrera, models.DO_NOTHING, db_column='id_carrera')
    id_competencia = models.ForeignKey(Competencia, models.DO_NOTHING, db_column='id_competencia')
    id_delegado = models.ForeignKey(Estudiante, models.DO_NOTHING, db_column='id_delegado')

    class Meta:
        managed = False
        db_table = 'registro_delegacion'
        unique_together = (('id_carrera', 'id_competencia'),)
        verbose_name = 'registro de delegación'
        verbose_name_plural = 'registros de delegación'

    def __str__(self):
        return f'{self.id_carrera} - {self.id_competencia}'


class NominaDeportista(models.Model):
    id_nomina_deportista = models.AutoField(primary_key=True)
    id_registro_delegacion = models.ForeignKey(RegistroDelegacion, models.DO_NOTHING, db_column='id_registro_delegacion')
    id_estudiante = models.ForeignKey(Estudiante, models.DO_NOTHING, db_column='id_estudiante')
    monto = models.DecimalField(max_digits=6, decimal_places=2, default=Decimal('2.00'))
    pagado = models.BooleanField(default=False)

    class Meta:
        managed = False
        db_table = 'nomina_deportista'
        unique_together = (('id_registro_delegacion', 'id_estudiante'),)
        verbose_name = 'nómina de deportista'
        verbose_name_plural = 'nómina de deportistas'

    def __str__(self):
        return f'{self.id_estudiante} ({self.id_registro_delegacion.id_carrera})'


# =====================================================================
#  4. ESTRUCTURA DEL TORNEO
# =====================================================================
class FaseGrupo(models.Model):
    id_fase_grupo = models.AutoField(primary_key=True)
    id_competencia = models.ForeignKey(Competencia, models.DO_NOTHING, db_column='id_competencia')
    id_disciplina_categoria = models.ForeignKey(DisciplinaCategoria, models.DO_NOTHING, db_column='id_disciplina_categoria')
    fase = models.CharField(max_length=15, choices=FASE_CHOICES)
    nombre = models.CharField(max_length=30)
    orden = models.IntegerField(default=1)

    class Meta:
        managed = False
        db_table = 'fase_grupo'
        unique_together = (('id_competencia', 'id_disciplina_categoria', 'nombre'),)
        verbose_name = 'fase / grupo'
        verbose_name_plural = 'fases / grupos'

    def __str__(self):
        return f'{self.id_disciplina_categoria} - {self.nombre}'


class Equipo(models.Model):
    id_equipo = models.AutoField(primary_key=True)
    nombre = models.CharField(max_length=75)
    id_registro_delegacion = models.ForeignKey(RegistroDelegacion, models.DO_NOTHING, db_column='id_registro_delegacion')
    id_disciplina_categoria = models.ForeignKey(DisciplinaCategoria, models.DO_NOTHING, db_column='id_disciplina_categoria')
    id_fase_grupo = models.ForeignKey(FaseGrupo, models.DO_NOTHING, db_column='id_fase_grupo', blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'equipo'
        unique_together = (('id_registro_delegacion', 'id_disciplina_categoria', 'nombre'),)

    def __str__(self):
        return self.nombre


class PlantillaEquipo(models.Model):
    id_plantilla_equipo = models.AutoField(primary_key=True)
    id_equipo = models.ForeignKey(Equipo, models.DB_CASCADE, db_column='id_equipo')  # ON DELETE CASCADE en la BD
    id_nomina_deportista = models.ForeignKey(NominaDeportista, models.DO_NOTHING, db_column='id_nomina_deportista')
    numero_camiseta = models.IntegerField(blank=True, null=True)
    es_capitan = models.BooleanField(default=False)

    class Meta:
        managed = False
        db_table = 'plantilla_equipo'
        unique_together = (('id_equipo', 'numero_camiseta'), ('id_equipo', 'id_nomina_deportista'),)
        verbose_name = 'plantilla de equipo'
        verbose_name_plural = 'plantillas de equipo'

    def __str__(self):
        return f'{self.id_equipo} - {self.id_nomina_deportista.id_estudiante}'


class InscripcionPrueba(models.Model):
    id_inscripcion_prueba = models.AutoField(primary_key=True)
    id_nomina_deportista = models.ForeignKey(NominaDeportista, models.DO_NOTHING, db_column='id_nomina_deportista')
    id_disciplina_categoria = models.ForeignKey(DisciplinaCategoria, models.DO_NOTHING, db_column='id_disciplina_categoria')
    fecha_inscripcion = models.DateTimeField(default=timezone.now)  # DEFAULT CURRENT_TIMESTAMP
    monto = models.DecimalField(max_digits=6, decimal_places=2, default=Decimal('2.00'))
    pagado = models.BooleanField(default=False)

    class Meta:
        managed = False
        db_table = 'inscripcion_prueba'
        unique_together = (('id_nomina_deportista', 'id_disciplina_categoria'),)
        verbose_name = 'inscripción a prueba'
        verbose_name_plural = 'inscripciones a pruebas'

    def __str__(self):
        return f'{self.id_nomina_deportista.id_estudiante} - {self.id_disciplina_categoria}'


# =====================================================================
#  5. RESULTADOS
# =====================================================================
class Encuentro(models.Model):
    id_encuentro = models.AutoField(primary_key=True)
    id_fase_grupo = models.ForeignKey(FaseGrupo, models.DO_NOTHING, db_column='id_fase_grupo')
    id_escenario = models.ForeignKey(Escenario, models.DO_NOTHING, db_column='id_escenario', blank=True, null=True)
    id_juez_arbitro = models.ForeignKey(JuezArbitro, models.DO_NOTHING, db_column='id_juez_arbitro', blank=True, null=True)
    fecha = models.DateField()
    hora = models.TimeField(blank=True, null=True)
    id_equipo_local = models.ForeignKey(Equipo, models.DO_NOTHING, db_column='id_equipo_local')
    id_equipo_visitante = models.ForeignKey(Equipo, models.DO_NOTHING, db_column='id_equipo_visitante', related_name='encuentro_id_equipo_visitante_set')
    puntaje_local = models.IntegerField(blank=True, null=True)
    puntaje_visitante = models.IntegerField(blank=True, null=True)
    id_equipo_ganador = models.ForeignKey(Equipo, models.DO_NOTHING, db_column='id_equipo_ganador', related_name='encuentro_id_equipo_ganador_set', blank=True, null=True)  # NULL = no jugado o empate
    walkover = models.BooleanField(default=False)
    estado = models.CharField(max_length=12, choices=ESTADO_ENCUENTRO_CHOICES, default='PROGRAMADO')

    class Meta:
        managed = False
        db_table = 'encuentro'

    def __str__(self):
        return f'{self.id_equipo_local} vs {self.id_equipo_visitante} ({self.fecha})'


class EncuentroIndividual(models.Model):
    id_encuentro_individual = models.AutoField(primary_key=True)
    id_fase_grupo = models.ForeignKey(FaseGrupo, models.DO_NOTHING, db_column='id_fase_grupo')
    id_escenario = models.ForeignKey(Escenario, models.DO_NOTHING, db_column='id_escenario', blank=True, null=True)
    id_juez_arbitro = models.ForeignKey(JuezArbitro, models.DO_NOTHING, db_column='id_juez_arbitro', blank=True, null=True)
    ronda = models.IntegerField(blank=True, null=True)
    mesa_tablero = models.IntegerField(blank=True, null=True)
    fecha = models.DateField()
    hora = models.TimeField(blank=True, null=True)
    id_inscripcion_a = models.ForeignKey(InscripcionPrueba, models.DO_NOTHING, db_column='id_inscripcion_a')
    id_inscripcion_b = models.ForeignKey(InscripcionPrueba, models.DO_NOTHING, db_column='id_inscripcion_b', related_name='encuentroindividual_id_inscripcion_b_set')
    puntaje_a = models.DecimalField(max_digits=3, decimal_places=1, blank=True, null=True)
    puntaje_b = models.DecimalField(max_digits=3, decimal_places=1, blank=True, null=True)
    id_inscripcion_ganadora = models.ForeignKey(InscripcionPrueba, models.DO_NOTHING, db_column='id_inscripcion_ganadora', related_name='encuentroindividual_id_inscripcion_ganadora_set', blank=True, null=True)  # NULL = no jugado o tablas
    tablas = models.BooleanField(default=False)
    walkover = models.BooleanField(default=False)
    estado = models.CharField(max_length=12, choices=ESTADO_ENCUENTRO_CHOICES, default='PROGRAMADO')

    class Meta:
        managed = False
        db_table = 'encuentro_individual'
        unique_together = (('id_fase_grupo', 'ronda', 'id_inscripcion_a'), ('id_fase_grupo', 'ronda', 'id_inscripcion_b'),)
        verbose_name = 'encuentro individual'
        verbose_name_plural = 'encuentros individuales'

    def __str__(self):
        return (f'{self.id_inscripcion_a.id_nomina_deportista.id_estudiante} vs '
                f'{self.id_inscripcion_b.id_nomina_deportista.id_estudiante} ({self.fecha})')


class ResultadoPruebaIndividual(models.Model):
    id_resultado = models.AutoField(primary_key=True)
    id_inscripcion_prueba = models.ForeignKey(InscripcionPrueba, models.DO_NOTHING, db_column='id_inscripcion_prueba', blank=True, null=True)
    id_equipo = models.ForeignKey(Equipo, models.DO_NOTHING, db_column='id_equipo', blank=True, null=True)  # relevos
    id_fase_grupo = models.ForeignKey(FaseGrupo, models.DO_NOTHING, db_column='id_fase_grupo')
    id_juez_arbitro = models.ForeignKey(JuezArbitro, models.DO_NOTHING, db_column='id_juez_arbitro', blank=True, null=True)
    intento = models.IntegerField(default=1)
    carril = models.IntegerField(blank=True, null=True)
    marca = models.DecimalField(max_digits=8, decimal_places=2, blank=True, null=True)
    unidad = models.CharField(max_length=10, choices=UNIDAD_CHOICES, blank=True, null=True)
    posicion = models.IntegerField(blank=True, null=True)
    descalificado = models.BooleanField(default=False)

    class Meta:
        managed = False
        db_table = 'resultado_prueba_individual'
        unique_together = (('id_inscripcion_prueba', 'id_fase_grupo', 'intento'), ('id_equipo', 'id_fase_grupo', 'intento'),)
        verbose_name = 'resultado de prueba individual'
        verbose_name_plural = 'resultados de pruebas individuales'

    def __str__(self):
        dueno = self.id_equipo if self.id_equipo_id else self.id_inscripcion_prueba
        return f'{dueno} - intento {self.intento}'


class SancionDeportiva(models.Model):
    id_sancion = models.AutoField(primary_key=True)
    id_encuentro = models.ForeignKey(Encuentro, models.DO_NOTHING, db_column='id_encuentro')
    id_nomina_deportista = models.ForeignKey(NominaDeportista, models.DO_NOTHING, db_column='id_nomina_deportista')
    id_juez_arbitro = models.ForeignKey(JuezArbitro, models.DO_NOTHING, db_column='id_juez_arbitro', blank=True, null=True)
    tipo = models.CharField(max_length=15, choices=TIPO_SANCION_CHOICES)
    multa = models.DecimalField(max_digits=6, decimal_places=2, default=Decimal('0.00'))
    partidos_suspension = models.IntegerField(default=0)
    pagada = models.BooleanField(default=False)
    descripcion = models.CharField(max_length=200, blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'sancion_deportiva'
        verbose_name = 'sanción deportiva'
        verbose_name_plural = 'sanciones deportivas'

    def __str__(self):
        return f'{self.get_tipo_display()} - {self.id_nomina_deportista.id_estudiante}'


class Premiacion(models.Model):
    id_premiacion = models.AutoField(primary_key=True)
    id_competencia = models.ForeignKey(Competencia, models.DO_NOTHING, db_column='id_competencia')
    id_disciplina_categoria = models.ForeignKey(DisciplinaCategoria, models.DO_NOTHING, db_column='id_disciplina_categoria')
    posicion = models.IntegerField(validators=[MinValueValidator(1), MaxValueValidator(3)])
    tipo_premio = models.CharField(max_length=30)
    id_equipo = models.ForeignKey(Equipo, models.DO_NOTHING, db_column='id_equipo', blank=True, null=True)
    id_inscripcion_prueba = models.ForeignKey(InscripcionPrueba, models.DO_NOTHING, db_column='id_inscripcion_prueba', blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'premiacion'
        unique_together = (('id_competencia', 'id_disciplina_categoria', 'posicion'),)
        verbose_name = 'premiación'
        verbose_name_plural = 'premiaciones'

    def __str__(self):
        return f'{self.id_disciplina_categoria} - puesto {self.posicion}'


# =====================================================================
#  6. PRESUPUESTO
# =====================================================================
class Presupuesto(models.Model):
    id_presupuesto = models.AutoField(primary_key=True)
    id_competencia = models.ForeignKey(Competencia, models.DO_NOTHING, db_column='id_competencia')
    id_disciplina = models.ForeignKey(Disciplina, models.DO_NOTHING, db_column='id_disciplina')
    # Lo calculan los triggers de la BD: no se edita desde formularios.
    valor_total = models.DecimalField(max_digits=10, decimal_places=2, default=Decimal('0.00'), editable=False)

    class Meta:
        managed = False
        db_table = 'presupuesto'
        unique_together = (('id_competencia', 'id_disciplina'),)

    def __str__(self):
        return f'{self.id_disciplina} - {self.id_competencia}'


class PresupuestoDetalle(models.Model):
    id_presupuesto_detalle = models.AutoField(primary_key=True)
    id_presupuesto = models.ForeignKey(Presupuesto, models.DB_CASCADE, db_column='id_presupuesto')  # ON DELETE CASCADE en la BD
    concepto = models.CharField(max_length=75)
    cantidad = models.IntegerField(validators=[MinValueValidator(1)])
    valor_unitario = models.DecimalField(max_digits=10, decimal_places=2, validators=[MinValueValidator(Decimal('0'))])
    subtotal = models.GeneratedField(  # columna calculada en MariaDB (STORED)
        expression=models.F('cantidad') * models.F('valor_unitario'),
        output_field=models.DecimalField(max_digits=12, decimal_places=2),
        db_persist=True,
    )

    class Meta:
        managed = False
        db_table = 'presupuesto_detalle'
        unique_together = (('id_presupuesto', 'concepto'),)
        verbose_name = 'detalle de presupuesto'
        verbose_name_plural = 'detalles de presupuesto'

    def __str__(self):
        return f'{self.concepto} x{self.cantidad}'
