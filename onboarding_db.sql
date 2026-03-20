-- ============================================================
--  SISTEMA DE ONBOARDING PARA MIPYMES
--  Tesis: Sistema Multiplataforma Inteligente para el
--         Onboarding Eficiente en Mipymes de Servicios
-- ============================================================
--  Base de datos: PostgreSQL
--  Fecha: 2026
-- ============================================================


-- ============================================================
--  1. ELIMINAR TABLAS (orden: hijas primero)
-- ============================================================

DROP TABLE IF EXISTS MESSAGE               CASCADE;
DROP TABLE IF EXISTS CONVERSATION          CASCADE;
DROP TABLE IF EXISTS TASK_PROGRESS         CASCADE;
DROP TABLE IF EXISTS TASK                  CASCADE;
DROP TABLE IF EXISTS ONBOARDING_STEP       CASCADE;
DROP TABLE IF EXISTS EMPLOYEE_ONBOARDING   CASCADE;
DROP TABLE IF EXISTS ONBOARDING_PLAN       CASCADE;
DROP TABLE IF EXISTS USER_ROLE             CASCADE;
DROP TABLE IF EXISTS APP_USER              CASCADE;
DROP TABLE IF EXISTS ROLE                  CASCADE;
DROP TABLE IF EXISTS EMPRESA               CASCADE;


-- ============================================================
--  2. CREAR TABLAS
-- ============================================================

-- ------------------------------------------------------------
--  EMPRESA
--  Almacena las Mipymes registradas en la plataforma.
-- ------------------------------------------------------------
CREATE TABLE EMPRESA (
    ID_EMPRESA      SERIAL          PRIMARY KEY,
    NOMBRE          VARCHAR(150)    NOT NULL,
    INDUSTRIA       VARCHAR(100),
    EMAIL           VARCHAR(150)    NOT NULL UNIQUE,
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
--  ROLE
--  Catálogo de roles disponibles en el sistema.
-- ------------------------------------------------------------
CREATE TABLE ROLE (
    ID_ROLE         SERIAL          PRIMARY KEY,
    NOMBRE          VARCHAR(80)     NOT NULL UNIQUE,
    DESCRIPCION     VARCHAR(300),
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
--  APP_USER
--  Usuarios del sistema. Renombrado de USER (palabra
--  reservada en PostgreSQL) a APP_USER para evitar
--  el uso obligatorio de comillas en cada consulta.
-- ------------------------------------------------------------
CREATE TABLE APP_USER (
    ID_USER         SERIAL          PRIMARY KEY,
    EMPRESA_ID      INT             NOT NULL
                        REFERENCES EMPRESA(ID_EMPRESA)
                        ON DELETE CASCADE,
    NOMBRE          VARCHAR(150)    NOT NULL,
    EMAIL           VARCHAR(150)    NOT NULL UNIQUE,
    PASSWORD        VARCHAR(255)    NOT NULL,
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
--  USER_ROLE
--  Asignación de roles a usuarios (N a N).
--  Un usuario puede tener varios roles.
--  Un rol puede estar asignado a varios usuarios.
-- ------------------------------------------------------------
CREATE TABLE USER_ROLE (
    ID_USER_ROLE        SERIAL          PRIMARY KEY,
    ID_USER             INT             NOT NULL
                            REFERENCES APP_USER(ID_USER)
                            ON DELETE CASCADE,
    ID_ROLE             INT             NOT NULL
                            REFERENCES ROLE(ID_ROLE)
                            ON DELETE CASCADE,
    FECHA_ASIGNACION    TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT           TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_user_role UNIQUE (ID_USER, ID_ROLE)
);


-- ------------------------------------------------------------
--  ONBOARDING_PLAN
--  Plan de onboarding definido por la empresa.
--  ES_PLANTILLA = TRUE indica que es un plan base
--  sugerido por la IA según la industria.
-- ------------------------------------------------------------
CREATE TABLE ONBOARDING_PLAN (
    ID_PLAN         SERIAL          PRIMARY KEY,
    ID_EMPRESA      INT             NOT NULL
                        REFERENCES EMPRESA(ID_EMPRESA)
                        ON DELETE CASCADE,
    NOMBRE          VARCHAR(150)    NOT NULL,
    DESCRIPCION     VARCHAR(300),
    ES_PLANTILLA    BOOLEAN         NOT NULL DEFAULT FALSE,
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
--  ONBOARDING_STEP
--  Etapas del plan de onboarding, ordenadas por ORDEN.
--  Ej: Paso 1 - Bienvenida, Paso 2 - Capacitación técnica
-- ------------------------------------------------------------
CREATE TABLE ONBOARDING_STEP (
    ID_STEP         SERIAL          PRIMARY KEY,
    ID_PLAN         INT             NOT NULL
                        REFERENCES ONBOARDING_PLAN(ID_PLAN)
                        ON DELETE CASCADE,
    TITULO          VARCHAR(150)    NOT NULL,
    DESCRIPCION     VARCHAR(300),
    ORDEN           INT             NOT NULL DEFAULT 1,
    DURACION_DIAS   INT,
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_orden_step       CHECK (ORDEN > 0),
    CONSTRAINT chk_duracion_step    CHECK (DURACION_DIAS IS NULL OR DURACION_DIAS > 0)
);


-- ------------------------------------------------------------
--  TASK
--  Tareas concretas dentro de cada etapa.
--  TIPO: 'DOCUMENTO', 'VIDEO', 'FORMULARIO', 'CONFIRMACION'
-- ------------------------------------------------------------
CREATE TABLE TASK (
    ID_TASK         SERIAL          PRIMARY KEY,
    ID_STEP         INT             NOT NULL
                        REFERENCES ONBOARDING_STEP(ID_STEP)
                        ON DELETE CASCADE,
    TITULO          VARCHAR(200)    NOT NULL,
    TIPO            VARCHAR(50)     NOT NULL DEFAULT 'CONFIRMACION',
    OBLIGATORIO     BOOLEAN         NOT NULL DEFAULT TRUE,
    ORDEN           INT             NOT NULL DEFAULT 1,
    FECHA_CREACION  TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT       TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_orden_task   CHECK (ORDEN > 0),
    CONSTRAINT chk_tipo_task    CHECK (TIPO IN ('DOCUMENTO', 'VIDEO', 'FORMULARIO', 'CONFIRMACION'))
);


-- ------------------------------------------------------------
--  EMPLOYEE_ONBOARDING
--  Instancia del proceso de onboarding asignado a un
--  empleado específico. Registra su estado y progreso.
--  ESTADO: PENDIENTE → EN_PROGRESO → COMPLETADO / CANCELADO
--  PROGRESO: 0.00 a 100.00 (porcentaje)
-- ------------------------------------------------------------
CREATE TABLE EMPLOYEE_ONBOARDING (
    ID_EMPLOYEE_ONBOARDING  SERIAL          PRIMARY KEY,
    ID_PLAN                 INT             NOT NULL
                                REFERENCES ONBOARDING_PLAN(ID_PLAN)
                                ON DELETE RESTRICT,
    ID_USER                 INT             NOT NULL
                                REFERENCES APP_USER(ID_USER)
                                ON DELETE CASCADE,
    ESTADO                  VARCHAR(50)     NOT NULL DEFAULT 'PENDIENTE',
    PROGRESO                DECIMAL(5,2)    NOT NULL DEFAULT 0.00,
    FECHA_INICIO            DATE,
    FECHA_FIN               DATE,
    FECHA_CREACION          TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT               TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_estado_eo    CHECK (ESTADO IN ('PENDIENTE', 'EN_PROGRESO', 'COMPLETADO', 'CANCELADO')),
    CONSTRAINT chk_progreso     CHECK (PROGRESO >= 0 AND PROGRESO <= 100),
    CONSTRAINT chk_fechas_eo    CHECK (FECHA_FIN IS NULL OR FECHA_FIN >= FECHA_INICIO),
    CONSTRAINT uq_user_plan     UNIQUE (ID_USER, ID_PLAN)
);


-- ------------------------------------------------------------
--  TASK_PROGRESS
--  Registro de avance por tarea para cada proceso
--  de onboarding. Una fila por tarea por empleado.
--  ESTADO: PENDIENTE → EN_PROGRESO → COMPLETADO / OMITIDO
-- ------------------------------------------------------------
CREATE TABLE TASK_PROGRESS (
    ID_TASK_PROGRESS        SERIAL          PRIMARY KEY,
    ID_EMPLOYEE_ONBOARDING  INT             NOT NULL
                                REFERENCES EMPLOYEE_ONBOARDING(ID_EMPLOYEE_ONBOARDING)
                                ON DELETE CASCADE,
    ID_TASK                 INT             NOT NULL
                                REFERENCES TASK(ID_TASK)
                                ON DELETE CASCADE,
    ESTADO                  VARCHAR(50)     NOT NULL DEFAULT 'PENDIENTE',
    FECHA_COMPLETADA        TIMESTAMP(0),
    FECHA_ACT               TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_estado_tp    CHECK (ESTADO IN ('PENDIENTE', 'EN_PROGRESO', 'COMPLETADO', 'OMITIDO')),
    CONSTRAINT uq_task_progress UNIQUE (ID_EMPLOYEE_ONBOARDING, ID_TASK)
);


-- ------------------------------------------------------------
--  CONVERSATION
--  Conversación del chatbot IA vinculada al proceso
--  de onboarding de un empleado.
-- ------------------------------------------------------------
CREATE TABLE CONVERSATION (
    ID_CONVERSATION         SERIAL          PRIMARY KEY,
    ID_EMPLOYEE_ONBOARDING  INT             NOT NULL
                                REFERENCES EMPLOYEE_ONBOARDING(ID_EMPLOYEE_ONBOARDING)
                                ON DELETE CASCADE,
    FECHA_CREACION          TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    FECHA_ACT               TIMESTAMP(0)    NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
--  MESSAGE
--  Mensajes individuales de cada conversación.
--  SENDER_TYPE: 'USER' (empleado), 'BOT' (IA), 'SYSTEM'
-- ------------------------------------------------------------
CREATE TABLE MESSAGE (
    ID_MESSAGE      SERIAL          PRIMARY KEY,
    ID_CONVERSATION INT             NOT NULL
                        REFERENCES CONVERSATION(ID_CONVERSATION)
                        ON DELETE CASCADE,
    SENDER_TYPE     VARCHAR(20)     NOT NULL,
    CONTENIDO       TEXT            NOT NULL,
    FECHA_ENVIO     TIMESTAMP(0)    NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_sender_type CHECK (SENDER_TYPE IN ('USER', 'BOT', 'SYSTEM'))
);


-- ============================================================
--  3. DATOS INICIALES (SEED)
-- ============================================================

-- Roles base del sistema
INSERT INTO ROLE (NOMBRE, DESCRIPCION) VALUES
    ('ADMIN_EMPRESA', 'Administrador de la empresa. Configura y gestiona el proceso de onboarding.'),
    ('EMPLEADO',      'Nuevo empleado que atraviesa el proceso de onboarding.');


-- ============================================================
--  FIN DEL SCRIPT
-- ============================================================