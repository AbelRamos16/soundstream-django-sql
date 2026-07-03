/* =========================================================
   FASE 3 - IMPLEMENTACIÓN SQL SERVER
   Proyecto: SoundStreamDB
   Versión actualizada para integración con Django Fase 4

   Este script realiza:
   1. Eliminación y creación limpia de la base de datos.
   2. Creación de esquemas: Catalogo, Operacion y Reportes.
   3. Creación de tipos de datos personalizados.
   4. Creación de tablas principales e intermedias.
   5. Inclusión de campos requeridos por Django:
      - Catalogo.Artista.foto
      - Catalogo.Album.portada
      - Catalogo.Cancion.preview
      - Operacion.Usuario.rol
   6. Creación de índices.
   7. Creación de logins, usuarios y permisos.
   ========================================================= */

USE master;
GO

/* =========================================================
   1. ELIMINAR BASE DE DATOS SI YA EXISTE
   ========================================================= */

IF DB_ID('SoundStreamDB') IS NOT NULL
BEGIN
    ALTER DATABASE SoundStreamDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SoundStreamDB;
END
GO

/* =========================================================
   2. CREAR BASE DE DATOS
   Nota: La carpeta C:\DBII\SoundStreamDB debe existir.
   ========================================================= */

CREATE DATABASE SoundStreamDB ON
(
    NAME = SoundStreamDB_dat,
    FILENAME = 'C:\DBII\SoundStreamDB\SoundStreamDB_dat.mdf',
    SIZE = 10MB,
    MAXSIZE = 50MB,
    FILEGROWTH = 5MB
)
LOG ON
(
    NAME = SoundStreamDB_log,
    FILENAME = 'C:\DBII\SoundStreamDB\SoundStreamDB_log.ldf',
    SIZE = 5MB,
    MAXSIZE = 25MB,
    FILEGROWTH = 5MB
);
GO

USE SoundStreamDB;
GO

/* =========================================================
   3. CREACIÓN DE ESQUEMAS
   ========================================================= */

CREATE SCHEMA Catalogo;
GO

CREATE SCHEMA Operacion;
GO

CREATE SCHEMA Reportes;
GO

/* =========================================================
   4. TIPOS DE DATOS PERSONALIZADOS
   ========================================================= */

CREATE TYPE dbo.t_nombre50 FROM NVARCHAR(50) NOT NULL;
GO

CREATE TYPE dbo.t_pais30 FROM NVARCHAR(30) NULL;
GO

/* =========================================================
   5. TABLAS DEL ESQUEMA CATALOGO
   ========================================================= */

CREATE TABLE Catalogo.Discografica
(
    idDiscografica INT IDENTITY(1,1) NOT NULL,
    nombreDiscografica dbo.t_nombre50,
    pais dbo.t_pais30,
    fechaFundacion DATE NULL,

    CONSTRAINT PK_Discografica 
        PRIMARY KEY (idDiscografica)
);
GO

CREATE TABLE Catalogo.Artista
(
    idArtista INT IDENTITY(1,1) NOT NULL,
    nombreArtistico dbo.t_nombre50,
    biografia NVARCHAR(200) NULL,
    idDiscografica INT NOT NULL,

    /* Campo usado por Django para mostrar imagen del artista */
    foto NVARCHAR(255) NULL,

    CONSTRAINT PK_Artista 
        PRIMARY KEY (idArtista),

    CONSTRAINT FK_Artista_Discografica
        FOREIGN KEY (idDiscografica)
        REFERENCES Catalogo.Discografica(idDiscografica)
);
GO

CREATE TABLE Catalogo.Album
(
    idAlbum INT IDENTITY(1,1) NOT NULL,
    titulo dbo.t_nombre50,
    fechaLanzamiento DATE NULL,
    idArtista INT NOT NULL,

    /* Campo usado por Django para mostrar portada del álbum */
    portada NVARCHAR(255) NULL,

    CONSTRAINT PK_Album 
        PRIMARY KEY (idAlbum),

    CONSTRAINT FK_Album_Artista
        FOREIGN KEY (idArtista)
        REFERENCES Catalogo.Artista(idArtista)
);
GO

CREATE TABLE Catalogo.Genero
(
    idGenero INT IDENTITY(1,1) NOT NULL,
    nombreGenero dbo.t_nombre50,

    CONSTRAINT PK_Genero 
        PRIMARY KEY (idGenero)
);
GO

CREATE TABLE Catalogo.Cancion
(
    idCancion INT IDENTITY(1,1) NOT NULL,
    titulo dbo.t_nombre50,
    duracion TIME NOT NULL,
    calidadAudio NVARCHAR(20) NOT NULL,
    numReproducciones INT NOT NULL 
        CONSTRAINT DF_Cancion_numReproducciones DEFAULT (0),
    idAlbum INT NOT NULL,

    /* 
       Campo usado por Django para guardar previews de Deezer.
       Se usa NVARCHAR(MAX) porque las URLs pueden ser largas.
    */
    preview NVARCHAR(MAX) NULL,

    CONSTRAINT PK_Cancion 
        PRIMARY KEY (idCancion),

    CONSTRAINT CK_Cancion_numReproducciones 
        CHECK (numReproducciones >= 0),

    CONSTRAINT CK_Cancion_calidadAudio 
        CHECK (calidadAudio IN ('128kbps','256kbps','320kbps','FLAC')),

    CONSTRAINT FK_Cancion_Album
        FOREIGN KEY (idAlbum)
        REFERENCES Catalogo.Album(idAlbum)
);
GO

/* =========================================================
   6. TABLAS DEL ESQUEMA OPERACION
   ========================================================= */

CREATE TABLE Operacion.Usuario
(
    idUsuario INT IDENTITY(1,1) NOT NULL,
    primerNombre NVARCHAR(35) NOT NULL,
    primerApellido NVARCHAR(35) NOT NULL,
    email NVARCHAR(80) NOT NULL,
    [password] NVARCHAR(100) NOT NULL,
    pais dbo.t_pais30,

    fechaRegistro DATE NOT NULL 
        CONSTRAINT DF_Usuario_fechaRegistro 
        DEFAULT (CAST(GETDATE() AS DATE)),

    estadoCuenta NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Usuario_estadoCuenta 
        DEFAULT ('Activo'),

    /*
       Campo usado por Django para manejar el tipo de usuario.

       Valores permitidos:
       - cliente / Cliente: usuario normal registrado desde la web.
       - admin / Administrador: usuario con permisos administrativos.

       Se aceptan ambas variantes porque el código Django puede enviar
       valores con mayúscula inicial o en minúsculas.
    */
    rol NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Usuario_rol 
        DEFAULT ('cliente'),

    CONSTRAINT PK_Usuario 
        PRIMARY KEY (idUsuario),

    CONSTRAINT UQ_Usuario_email 
        UNIQUE (email),

    CONSTRAINT CK_Usuario_estadoCuenta 
        CHECK (estadoCuenta IN ('Activo','Cancelado','Vencido')),

    CONSTRAINT CK_Usuario_rol 
        CHECK (rol IN ('cliente','Cliente','admin','Administrador'))
);
GO

CREATE TABLE Operacion.Suscripcion
(
    idSuscripcion INT IDENTITY(1,1) NOT NULL,
    tipoPlan NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Suscripcion_tipoPlan DEFAULT ('Free'),
    fechaInicio DATE NOT NULL 
        CONSTRAINT DF_Suscripcion_fechaInicio DEFAULT (CAST(GETDATE() AS DATE)),
    fechaFin DATE NULL,
    estado NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Suscripcion_estado DEFAULT ('Activa'),
    idUsuario INT NOT NULL,

    CONSTRAINT PK_Suscripcion 
        PRIMARY KEY (idSuscripcion),

    CONSTRAINT CK_Suscripcion_tipoPlan 
        CHECK (tipoPlan IN ('Free','Premium','Familiar')),

    CONSTRAINT CK_Suscripcion_estado 
        CHECK (estado IN ('Activa','Cancelada','Vencida')),

    CONSTRAINT CK_Suscripcion_fechas 
        CHECK (fechaFin IS NULL OR fechaFin >= fechaInicio),

    CONSTRAINT FK_Suscripcion_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario)
);
GO

CREATE TABLE Operacion.Playlist
(
    idPlaylist INT IDENTITY(1,1) NOT NULL,
    nombre dbo.t_nombre50,
    descripcion NVARCHAR(150) NULL,
    tipoVisibilidad NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Playlist_tipoVisibilidad DEFAULT ('publica'),
    idUsuario INT NOT NULL,

    CONSTRAINT PK_Playlist 
        PRIMARY KEY (idPlaylist),

    CONSTRAINT CK_Playlist_tipoVisibilidad 
        CHECK (tipoVisibilidad IN ('publica','privada')),

    CONSTRAINT FK_Playlist_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario)
);
GO

CREATE TABLE Operacion.Reproduccion
(
    idReproduccion INT IDENTITY(1,1) NOT NULL,
    fecha DATETIME NOT NULL 
        CONSTRAINT DF_Reproduccion_fecha DEFAULT (GETDATE()),
    tiempoEscuchado TIME NOT NULL,
    paisOrigen NVARCHAR(50) NOT NULL,
    idUsuario INT NOT NULL,
    idCancion INT NOT NULL,

    CONSTRAINT PK_Reproduccion 
        PRIMARY KEY (idReproduccion),

    CONSTRAINT FK_Reproduccion_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario),

    CONSTRAINT FK_Reproduccion_Cancion
        FOREIGN KEY (idCancion)
        REFERENCES Catalogo.Cancion(idCancion)
);
GO

CREATE TABLE Operacion.Pago
(
    idPago INT IDENTITY(1,1) NOT NULL,
    monto DECIMAL(10,2) NOT NULL,
    fechaPago DATETIME NOT NULL 
        CONSTRAINT DF_Pago_fechaPago DEFAULT (GETDATE()),
    metodoPago NVARCHAR(30) NOT NULL 
        CONSTRAINT DF_Pago_metodoPago DEFAULT ('Tarjeta de Crédito'),
    resultado NVARCHAR(20) NOT NULL 
        CONSTRAINT DF_Pago_resultado DEFAULT ('Aprobado'),
    idSuscripcion INT NOT NULL,

    CONSTRAINT PK_Pago 
        PRIMARY KEY (idPago),

    CONSTRAINT CK_Pago_monto 
        CHECK (monto > 0),

    CONSTRAINT CK_Pago_metodoPago 
        CHECK (metodoPago IN ('Paypal','Tarjeta de Crédito')),

    CONSTRAINT CK_Pago_resultado 
        CHECK (resultado IN ('Aprobado','Fallido')),

    CONSTRAINT FK_Pago_Suscripcion
        FOREIGN KEY (idSuscripcion)
        REFERENCES Operacion.Suscripcion(idSuscripcion)
);
GO

CREATE TABLE Operacion.Regalia
(
    idRegalia INT IDENTITY(1,1) NOT NULL,
    monto DECIMAL(10,4) NOT NULL,
    fechaCalculo DATE NOT NULL 
        CONSTRAINT DF_Regalia_fechaCalculo DEFAULT (CAST(GETDATE() AS DATE)),
    idReproduccion INT NOT NULL,
    idCancion INT NOT NULL,
    idArtista INT NOT NULL,

    CONSTRAINT PK_Regalia 
        PRIMARY KEY (idRegalia),

    CONSTRAINT CK_Regalia_monto 
        CHECK (monto >= 0),

    CONSTRAINT UQ_Regalia_Reproduccion 
        UNIQUE (idReproduccion),

    CONSTRAINT FK_Regalia_Reproduccion
        FOREIGN KEY (idReproduccion)
        REFERENCES Operacion.Reproduccion(idReproduccion),

    CONSTRAINT FK_Regalia_Cancion
        FOREIGN KEY (idCancion)
        REFERENCES Catalogo.Cancion(idCancion),

    CONSTRAINT FK_Regalia_Artista
        FOREIGN KEY (idArtista)
        REFERENCES Catalogo.Artista(idArtista)
);
GO

/* =========================================================
   7. TABLAS INTERMEDIAS
   ========================================================= */

CREATE TABLE Operacion.Cancion_Genero
(
    idCancion INT NOT NULL,
    idGenero INT NOT NULL,

    CONSTRAINT PK_Cancion_Genero 
        PRIMARY KEY (idCancion, idGenero),

    CONSTRAINT FK_CancionGenero_Cancion
        FOREIGN KEY (idCancion)
        REFERENCES Catalogo.Cancion(idCancion),

    CONSTRAINT FK_CancionGenero_Genero
        FOREIGN KEY (idGenero)
        REFERENCES Catalogo.Genero(idGenero)
);
GO

CREATE TABLE Operacion.Cancion_Playlist
(
    idCancion INT NOT NULL,
    idPlaylist INT NOT NULL,

    CONSTRAINT PK_Cancion_Playlist 
        PRIMARY KEY (idCancion, idPlaylist),

    CONSTRAINT FK_CancionPlaylist_Cancion
        FOREIGN KEY (idCancion)
        REFERENCES Catalogo.Cancion(idCancion),

    CONSTRAINT FK_CancionPlaylist_Playlist
        FOREIGN KEY (idPlaylist)
        REFERENCES Operacion.Playlist(idPlaylist)
);
GO

CREATE TABLE Operacion.Cancion_Usuario
(
    idUsuario INT NOT NULL,
    idCancion INT NOT NULL,

    CONSTRAINT PK_Cancion_Usuario 
        PRIMARY KEY (idUsuario, idCancion),

    CONSTRAINT FK_CancionUsuario_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario),

    CONSTRAINT FK_CancionUsuario_Cancion
        FOREIGN KEY (idCancion)
        REFERENCES Catalogo.Cancion(idCancion)
);
GO

CREATE TABLE Operacion.Usuario_Album
(
    idUsuario INT NOT NULL,
    idAlbum INT NOT NULL,
    fechaGuardado DATE NOT NULL 
        CONSTRAINT DF_UsuarioAlbum_fechaGuardado DEFAULT (CAST(GETDATE() AS DATE)),

    CONSTRAINT PK_Usuario_Album 
        PRIMARY KEY (idUsuario, idAlbum),

    CONSTRAINT FK_UsuarioAlbum_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario),

    CONSTRAINT FK_UsuarioAlbum_Album
        FOREIGN KEY (idAlbum)
        REFERENCES Catalogo.Album(idAlbum)
);
GO

CREATE TABLE Operacion.Usuario_Artista
(
    idUsuario INT NOT NULL,
    idArtista INT NOT NULL,

    CONSTRAINT PK_Usuario_Artista 
        PRIMARY KEY (idUsuario, idArtista),

    CONSTRAINT FK_UsuarioArtista_Usuario
        FOREIGN KEY (idUsuario)
        REFERENCES Operacion.Usuario(idUsuario),

    CONSTRAINT FK_UsuarioArtista_Artista
        FOREIGN KEY (idArtista)
        REFERENCES Catalogo.Artista(idArtista)
);
GO

ALTER TABLE Operacion.Usuario
DROP CONSTRAINT CK_Usuario_rol;
GO

ALTER TABLE Operacion.Usuario
ADD CONSTRAINT CK_Usuario_rol
CHECK (rol IN ('Cliente', 'Administrador', 'cliente', 'admin', 'Usuario'));
GO

/* =========================================================
   8. ÍNDICES PARA OPTIMIZACIÓN
   ========================================================= */

CREATE INDEX IX_Artista_idDiscografica 
ON Catalogo.Artista(idDiscografica);
GO

CREATE INDEX IX_Album_idArtista 
ON Catalogo.Album(idArtista);
GO

CREATE INDEX IX_Cancion_idAlbum 
ON Catalogo.Cancion(idAlbum);
GO

CREATE INDEX IX_Cancion_titulo 
ON Catalogo.Cancion(titulo);
GO

CREATE INDEX IX_Usuario_email 
ON Operacion.Usuario(email);
GO

CREATE INDEX IX_Suscripcion_idUsuario 
ON Operacion.Suscripcion(idUsuario);
GO

CREATE INDEX IX_Suscripcion_estado 
ON Operacion.Suscripcion(estado);
GO

CREATE INDEX IX_Pago_idSuscripcion 
ON Operacion.Pago(idSuscripcion);
GO

CREATE INDEX IX_Pago_fechaPago 
ON Operacion.Pago(fechaPago);
GO

CREATE INDEX IX_Reproduccion_idUsuario 
ON Operacion.Reproduccion(idUsuario);
GO

CREATE INDEX IX_Reproduccion_idCancion 
ON Operacion.Reproduccion(idCancion);
GO

CREATE INDEX IX_Reproduccion_fecha 
ON Operacion.Reproduccion(fecha);
GO

CREATE INDEX IX_Regalia_idArtista 
ON Operacion.Regalia(idArtista);
GO

CREATE INDEX IX_Regalia_idCancion 
ON Operacion.Regalia(idCancion);
GO

CREATE INDEX IX_Regalia_fechaCalculo 
ON Operacion.Regalia(fechaCalculo);
GO


/* =========================================================
   9. LOGINS, USUARIOS Y PERMISOS
   ========================================================= */

USE master;
GO

/* Login administrador */
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'AbelRamosLogin')
BEGIN
    CREATE LOGIN AbelRamosLogin
    WITH PASSWORD = 'Admin_Abel2026#',
    CHECK_POLICY = ON,
    CHECK_EXPIRATION = OFF;
END
GO

/* Login usuario normal 1 */
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'SthefanoLogin')
BEGIN
    CREATE LOGIN SthefanoLogin
    WITH PASSWORD = 'User_Sthefano2026#',
    CHECK_POLICY = ON,
    CHECK_EXPIRATION = OFF;
END
GO

/* Login usuario normal 2 */
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'JulianLogin')
BEGIN
    CREATE LOGIN JulianLogin
    WITH PASSWORD = 'User_Julian2026#',
    CHECK_POLICY = ON,
    CHECK_EXPIRATION = OFF;
END
GO

USE SoundStreamDB;
GO

/* Usuario administrador dentro de la base */
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'AbelRamos')
BEGIN
    CREATE USER AbelRamos FOR LOGIN AbelRamosLogin;
END
GO

/* Usuario normal 1 dentro de la base */
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'SthefanoZambrano')
BEGIN
    CREATE USER SthefanoZambrano FOR LOGIN SthefanoLogin;
END
GO

/* Usuario normal 2 dentro de la base */
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'JulianPacheco')
BEGIN
    CREATE USER JulianPacheco FOR LOGIN JulianLogin;
END
GO

/* Permisos de administrador */
ALTER ROLE db_owner ADD MEMBER AbelRamos;
GO

/* Permisos usuario normal 1 */
GRANT SELECT, INSERT, UPDATE ON SCHEMA::Operacion TO SthefanoZambrano;
GRANT SELECT ON SCHEMA::Catalogo TO SthefanoZambrano;
GRANT SELECT ON SCHEMA::Reportes TO SthefanoZambrano;
GO

/* Permisos usuario normal 2 */
GRANT SELECT, INSERT, UPDATE ON SCHEMA::Operacion TO JulianPacheco;
GRANT SELECT ON SCHEMA::Catalogo TO JulianPacheco;
GRANT SELECT ON SCHEMA::Reportes TO JulianPacheco;
GO

/* =========================================================
   FIN DEL SCRIPT BASE
   Después de ejecutar este archivo, ejecutar:
   1. objetos_programables.sql
   2. python manage.py migrate
   3. python manage.py fotos_artistas
   4. python manage.py portadas_albumes
   5. python manage.py previews_canciones
   6. python manage.py runserver
   ========================================================= */

/* 8. DATOS DE PRUEBA - ESCENARIO REALISTA TIPO SPOTIFY */

/*DISCOGRAFICA*/
INSERT INTO Catalogo.Discografica (nombreDiscografica, pais, fechaFundacion)
VALUES
('Sony Music Entertainment', 'Estados Unidos', '1929-01-01'),
('Universal Music Group', 'Países Bajos', '1934-09-01'),
('Warner Music Group', 'Estados Unidos', '1958-03-19'),
('EMI Records', 'Reino Unido', '1931-03-01'),
('Atlantic Records', 'Estados Unidos', '1947-10-01'),
('Republic Records', 'Estados Unidos', '1995-01-01'),
('Columbia Records', 'Estados Unidos', '1887-01-01'),
('Interscope Records', 'Estados Unidos', '1990-01-01'),
('Rimas Entertainment', 'Puerto Rico', '2014-01-01'),
('Dale Play Records', 'Argentina', '2017-01-01');
GO

/*GENERO*/

INSERT INTO Catalogo.Genero (nombreGenero)
VALUES
('Reguetón'),
('Pop Latino'),
('Urbano Latino'),
('Trap Latino'),
('Pop'),
('Rock'),
('Rock Alternativo'),
('R&B'),
('Hip Hop'),
('Electrónica'),
('Dance'),
('K-Pop'),
('Indie'),
('Funk'),
('Soul');
GO

/*ARTISTA*/
INSERT INTO Catalogo.Artista (nombreArtistico, biografia, idDiscografica)
VALUES
('Bad Bunny','Artista puertorriqueño de música urbana y latina.',9),
('Mora','Cantautor puertorriqueño de música urbana.',9),
('Eladio Carrión','Rapero y trap latino puertorriqueño.',9),
('Arcángel','Cantante puertorriqueño de reguetón y trap latino.',9),
('Karol G','Cantante colombiana de reguetón y pop latino.',2),
('Feid','Cantante colombiano de música urbana.',2),
('J Balvin','Artista colombiano de reguetón internacional.',2),
('Maluma','Cantante colombiano de pop urbano latino.',2),
('Rosalía','Cantante española de pop, flamenco y música urbana.',1),
('Shakira','Cantante colombiana de pop latino global.',1),
('Camilo','Cantautor colombiano de pop latino.',1),
('CNCO','Boyband latina de pop y reguetón.',1),
('Dua Lipa','Cantante británica de pop y dance pop.',3),
('Ed Sheeran','Cantautor británico de pop y música acústica.',3),
('Coldplay','Banda británica de rock alternativo.',3),
('David Guetta','DJ y productor francés de música electrónica.',3),
('Taylor Swift','Cantautora estadounidense de pop y country.',6),
('Drake','Rapero canadiense de hip hop y R&B.',6),
('The Weeknd','Cantante canadiense de pop y R&B.',6),
('Ariana Grande','Cantante estadounidense de pop y R&B.',6),
('Bruno Mars','Cantante estadounidense de pop, funk y R&B.',5),
('Cardi B','Rapera estadounidense de hip hop.',5),
('Charlie Puth','Cantante estadounidense de pop moderno.',5),
('Sia','Cantante australiana de pop alternativo.',5),
('Adele','Cantante británica de pop soul.',7),
('Harry Styles','Cantante británico de pop rock.',7),
('Beyoncé','Cantante estadounidense de pop y R&B.',7),
('Lizzo','Cantante estadounidense de pop, soul y hip hop.',7),
('Billie Eilish','Cantante estadounidense de pop alternativo.',8),
('Lady Gaga','Cantante estadounidense de pop y electrónica.',8),
('Eminem','Rapero estadounidense de hip hop.',8),
('Kendrick Lamar','Rapero estadounidense de hip hop consciente.',8),
('Queen','Banda británica de rock clásico.',4),
('The Beatles','Banda británica de rock y pop.',4),
('Sam Smith','Cantante británico de pop y soul.',4),
('Lewis Capaldi','Cantautor escocés de pop emocional.',4),
('Bizarrap','Productor argentino reconocido por sus sesiones musicales.',10),
('Nicki Nicole','Cantante argentina de trap, rap y pop.',10),
('Trueno','Rapero argentino de freestyle y hip hop.',10),
('Duki','Cantante argentino de trap latino.',10),
('Anuel AA','Cantante puertorriqueño de trap latino y reguetón.',2),
('Ozuna','Cantante puertorriqueño de reguetón y música urbana.',2),
('Sebastián Yatra','Cantante colombiano de pop latino.',1),
('Reik','Banda mexicana de pop latino.',1),
('Maroon 5','Banda estadounidense de pop rock.',3),
('Imagine Dragons','Banda estadounidense de rock alternativo.',3),
('Post Malone','Cantante estadounidense de hip hop, pop y trap.',6),
('Doja Cat','Cantante estadounidense de pop, rap y R&B.',6),
('Daft Punk','Dúo francés de música electrónica.',2),
('The Weeknd Legacy','Proyecto musical asociado al pop y R&B internacional.',6);
GO

INSERT INTO Catalogo.Album (titulo, fechaLanzamiento, idArtista)
VALUES
-- 1 Bad Bunny
('Un Verano Sin Ti','2022-05-06',1),

-- 2 Mora
('Microdosis','2022-04-01',2),

-- 3 Eladio
('3MEN2 KBRN','2021-03-19',3),

-- 4 Arcángel
('Sr. Santos','2022-12-01',4),

-- 5 Karol G
('Mañana Será Bonito','2023-02-24',5),

-- 6 Feid
('Feliz Cumpleaños Ferxxo','2022-09-14',6),

-- 7 J Balvin
('Colores','2020-03-19',7),

-- 8 Maluma
('Papi Juancho','2020-08-21',8),

-- 9 Rosalía
('Motomami','2022-03-18',9),

-- 10 Shakira
('El Dorado','2017-05-26',10),

-- 11 Camilo
('Por Primera Vez','2020-04-17',11),

-- 12 CNCO
('Déjà Vu','2021-02-05',12),

-- 13 Dua Lipa
('Future Nostalgia','2020-03-27',13),

-- 14 Ed Sheeran
('Divide','2017-03-03',14),

-- 15 Coldplay
('Music of the Spheres','2021-10-15',15),

-- 16 David Guetta
('7','2018-09-14',16),

-- 17 Taylor Swift
('Midnights','2022-10-21',17),

-- 18 Drake
('Scorpion','2018-06-29',18),

-- 19 The Weeknd
('After Hours','2020-03-20',19),

-- 20 Ariana Grande
('Positions','2020-10-30',20),

-- 21 Bruno Mars
('24K Magic','2016-11-18',21),

-- 22 Cardi B
('Invasion of Privacy','2018-04-06',22),

-- 23 Charlie Puth
('Voicenotes','2018-05-11',23),

-- 24 Sia
('This Is Acting','2016-01-29',24),

-- 25 Adele
('30','2021-11-19',25),

-- 26 Harry Styles
('Harry Styles','2017-05-12',26),

-- 27 Beyoncé
('Renaissance','2022-07-29',27),

-- 28 Lizzo
('Special','2022-07-15',28),

-- 29 Billie Eilish
('Happier Than Ever','2021-07-30',29),

-- 30 Lady Gaga
('Chromatica','2020-05-29',30),

-- 31 Eminem
('Music to Be Murdered By','2020-01-17',31),

-- 32 Kendrick Lamar
('DAMN','2017-04-14',32),

-- 33 Queen
('A Night at the Opera','1975-11-21',33),

-- 34 The Beatles
('Abbey Road','1969-09-26',34),

-- 35 Sam Smith
('Gloria','2023-01-27',35),

-- 36 Lewis Capaldi
('Divinely Uninspired','2019-05-17',36),

-- 37 Bizarrap
('BZRP Music Sessions','2023-01-01',37),

-- 38 Nicki Nicole
('Parte de Mi','2021-10-28',38),

-- 39 Trueno
('Bien o Mal','2022-05-12',39),

-- 40 Duki
('Desde el Fin del Mundo','2021-04-22',40),

-- 41 Anuel
('Emmanuel','2020-05-29',41),

-- 42 Ozuna
('ENOC','2020-09-04',42),

-- 43 Sebastián Yatra
('Dharma','2022-01-28',43),

-- 44 Reik
('Ahora','2019-05-31',44),

-- 45 Maroon 5
('Red Pill Blues','2017-11-03',45),

-- 46 Imagine Dragons
('Evolve','2017-06-23',46),

-- 47 Post Malone
('Hollywood’s Bleeding','2019-09-06',47),

-- 48 Doja Cat
('Planet Her','2021-06-25',48),

-- 49 Daft Punk
('Random Access Memories','2013-05-17',49),

-- 50 The Weeknd Legacy
('Legacy Collection','2024-01-01',50);
GO

/*CANCION*/

INSERT INTO Catalogo.Cancion (titulo, duracion, calidadAudio, numReproducciones, idAlbum)
VALUES
('Tití Me Preguntó','00:04:03','320kbps',2500000,1),
('Me Porto Bonito','00:02:58','320kbps',3100000,1),

('La Inocente','00:03:22','320kbps',850000,2),
('Memorias','00:03:10','320kbps',640000,2),

('Mbappe','00:03:18','320kbps',900000,3),
('Coco Chanel','00:03:28','320kbps',1200000,3),

('JS4E','00:03:45','320kbps',700000,4),
('La Jumpa','00:04:15','320kbps',1800000,4),

('Provenza','00:03:30','320kbps',2200000,5),
('Mientras Me Curo del Cora','00:02:44','320kbps',1600000,5),

('Normal','00:02:51','320kbps',1200000,6),
('Feliz Cumpleaños Ferxxo','00:02:36','320kbps',950000,6),

('Rojo','00:02:30','320kbps',800000,7),
('Amarillo','00:02:37','320kbps',780000,7),

('Hawái','00:03:20','320kbps',2100000,8),
('ADMV','00:03:14','320kbps',1400000,8),

('Despechá','00:02:37','320kbps',1700000,9),
('Saoko','00:02:17','320kbps',1300000,9),

('Chantaje','00:03:16','320kbps',1900000,10),
('Me Enamoré','00:03:45','320kbps',1200000,10),

('Favorito','00:03:29','320kbps',900000,11),
('Tutu','00:02:58','320kbps',1100000,11),

('Tan Enamorados','00:03:31','320kbps',450000,12),
('Por Amarte Así','00:03:52','320kbps',500000,12),

('Levitating','00:03:23','320kbps',3600000,13),
('Don’t Start Now','00:03:03','320kbps',4000000,13),

('Shape of You','00:03:53','320kbps',5200000,14),
('Perfect','00:04:23','320kbps',4800000,14),

('Higher Power','00:03:31','320kbps',1600000,15),
('My Universe','00:03:46','320kbps',2400000,15),

('Titanium','00:04:05','320kbps',3000000,16),
('Say My Name','00:03:18','320kbps',1700000,16),

('Anti-Hero','00:03:20','320kbps',3900000,17),
('Lavender Haze','00:03:22','320kbps',2500000,17),

('God’s Plan','00:03:19','320kbps',4500000,18),
('In My Feelings','00:03:38','320kbps',3500000,18),

('Blinding Lights','00:03:20','FLAC',5200000,19),
('Save Your Tears','00:03:35','320kbps',3400000,19),

('Positions','00:02:52','320kbps',2900000,20),
('34+35','00:02:53','320kbps',2500000,20),

('24K Magic','00:03:46','320kbps',2800000,21),
('That’s What I Like','00:03:26','320kbps',3300000,21),

('Bodak Yellow','00:03:43','320kbps',2100000,22),
('I Like It','00:04:13','320kbps',2600000,22),

('Attention','00:03:31','320kbps',2700000,23),
('How Long','00:03:18','320kbps',1900000,23),

('Cheap Thrills','00:03:31','320kbps',3200000,24),
('Unstoppable','00:03:37','320kbps',2300000,24),

('Easy On Me','00:03:44','FLAC',3700000,25),
('Oh My God','00:03:45','320kbps',1900000,25),

('Sign of the Times','00:05:40','FLAC',2200000,26),
('Kiwi','00:02:56','320kbps',1000000,26),

('Break My Soul','00:04:38','320kbps',2100000,27),
('Cuff It','00:03:45','320kbps',2400000,27),

('About Damn Time','00:03:11','320kbps',2600000,28),
('2 Be Loved','00:03:07','320kbps',900000,28),

('Happier Than Ever','00:04:58','FLAC',2700000,29),
('Therefore I Am','00:02:54','320kbps',1800000,29),

('Rain On Me','00:03:02','320kbps',2300000,30),
('Stupid Love','00:03:13','320kbps',1200000,30),

('Godzilla','00:03:30','320kbps',3000000,31),
('Darkness','00:05:38','320kbps',900000,31),

('HUMBLE.','00:02:57','320kbps',3400000,32),
('DNA.','00:03:05','320kbps',2400000,32),

('Bohemian Rhapsody','00:05:55','FLAC',4200000,33),
('Love of My Life','00:03:38','320kbps',1900000,33),

('Come Together','00:04:20','FLAC',3300000,34),
('Here Comes the Sun','00:03:05','320kbps',3700000,34),

('Unholy','00:02:36','320kbps',2600000,35),
('I’m Not Here To Make Friends','00:03:49','320kbps',800000,35),

('Someone You Loved','00:03:02','320kbps',3900000,36),
('Before You Go','00:03:35','320kbps',2100000,36),

('BZRP Music Sessions #53','00:03:37','FLAC',4000000,37),
('BZRP Music Sessions #52','00:03:18','320kbps',2800000,37),

('Wapo Traketero','00:02:52','320kbps',900000,38),
('Colocao','00:02:43','320kbps',700000,38),

('Dance Crip','00:02:45','320kbps',850000,39),
('Feel Me??','00:03:01','320kbps',600000,39),

('She Don’t Give a FO','00:03:22','320kbps',1200000,40),
('Goteo','00:02:44','320kbps',1600000,40),

('Secreto','00:04:18','320kbps',2000000,41),
('China','00:05:01','320kbps',2700000,41),

('Caramelo','00:03:38','320kbps',1400000,42),
('Del Mar','00:03:35','320kbps',900000,42),

('Tacones Rojos','00:03:09','320kbps',1800000,43),
('Pareja del Año','00:03:15','320kbps',1600000,43),

('Ya Me Enteré','00:03:25','320kbps',1200000,44),
('Creo en Ti','00:03:39','320kbps',1100000,44),

('Girls Like You','00:03:55','320kbps',3600000,45),
('What Lovers Do','00:03:19','320kbps',1800000,45),

('Believer','00:03:24','320kbps',4300000,46),
('Thunder','00:03:07','320kbps',3900000,46),

('Circles','00:03:35','320kbps',3800000,47),
('Sunflower','00:02:38','320kbps',4600000,47),

('Woman','00:02:52','320kbps',2200000,48),
('Kiss Me More','00:03:28','320kbps',3400000,48),

('Get Lucky','00:06:09','FLAC',4100000,49),
('Instant Crush','00:05:37','320kbps',2100000,49),

('Starboy Legacy','00:03:50','320kbps',1500000,50),
('After Dark Legacy','00:03:42','320kbps',950000,50);
GO

/*USUARIOS*/

INSERT INTO Operacion.Usuario (primerNombre, primerApellido, email, [password], pais, estadoCuenta)
VALUES
('Michelle','Altamirano','michelle.altamirano1@email.com','pass001','Ecuador','Activo'),
('Josue','Chiriboga','josue.chiriboga2@email.com','pass002','Ecuador','Activo'),
('Camila','Simbaña','camila.simbana3@email.com','pass003','Ecuador','Activo'),
('Mateo','Cueva','mateo.cueva4@email.com','pass004','Ecuador','Activo'),
('Gabriel','Bedón','gabriel.bedon5@email.com','pass005','Ecuador','Activo'),

('Valentina','Torres','valentina.torres6@email.com','pass006','Colombia','Activo'),
('Sebastián','Rojas','sebastian.rojas7@email.com','pass007','Perú','Activo'),
('Daniela','Paredes','daniela.paredes8@email.com','pass008','Ecuador','Activo'),
('Andrés','Mendoza','andres.mendoza9@email.com','pass009','Colombia','Activo'),
('Sofía','González','sofia.gonzalez10@email.com','pass010','Chile','Activo'),

('Luis','Ramírez','luis.ramirez11@email.com','pass011','México','Activo'),
('Paula','Morales','paula.morales12@email.com','pass012','Ecuador','Activo'),
('Carlos','Ortega','carlos.ortega13@email.com','pass013','Perú','Activo'),
('Fernanda','López','fernanda.lopez14@email.com','pass014','Colombia','Activo'),
('Jorge','Vera','jorge.vera15@email.com','pass015','Ecuador','Activo'),

('Natalia','Reyes','natalia.reyes16@email.com','pass016','Argentina','Activo'),
('Diego','Salazar','diego.salazar17@email.com','pass017','Ecuador','Activo'),
('María','Castro','maria.castro18@email.com','pass018','Chile','Activo'),
('Alejandro','Peña','alejandro.pena19@email.com','pass019','Perú','Activo'),
('Lucía','Navarro','lucia.navarro20@email.com','pass020','Colombia','Activo'),

('Ricardo','Flores','ricardo.flores21@email.com','pass021','México','Activo'),
('Carolina','Herrera','carolina.herrera22@email.com','pass022','Ecuador','Activo'),
('Esteban','Campos','esteban.campos23@email.com','pass023','Chile','Activo'),
('Daniel','Cruz','daniel.cruz24@email.com','pass024','Perú','Activo'),
('Ana','Vargas','ana.vargas25@email.com','pass025','Colombia','Activo'),

('Fernando','Ríos','fernando.rios26@email.com','pass026','Ecuador','Activo'),
('Isabella','Mora','isabella.mora27@email.com','pass027','Colombia','Activo'),
('Pablo','Espinoza','pablo.espinoza28@email.com','pass028','Chile','Activo'),
('Gabriela','Silva','gabriela.silva29@email.com','pass029','Perú','Activo'),
('Hugo','Medina','hugo.medina30@email.com','pass030','México','Activo'),

('Verónica','Almeida','veronica.almeida31@email.com','pass031','Ecuador','Activo'),
('Santiago','Ruiz','santiago.ruiz32@email.com','pass032','Colombia','Activo'),
('Tatiana','Quintero','tatiana.quintero33@email.com','pass033','Ecuador','Activo'),
('Kevin','Bravo','kevin.bravo34@email.com','pass034','Chile','Activo'),
('Juliana','Cárdenas','juliana.cardenas35@email.com','pass035','Perú','Activo'),

('Mauricio','León','mauricio.leon36@email.com','pass036','Ecuador','Activo'),
('Andrea','Cedeño','andrea.cedeno37@email.com','pass037','Ecuador','Activo'),
('Roberto','Guerrero','roberto.guerrero38@email.com','pass038','México','Activo'),
('Patricia','Santos','patricia.santos39@email.com','pass039','Colombia','Activo'),
('Iván','Delgado','ivan.delgado40@email.com','pass040','Chile','Activo'),

('Elena','Paz','elena.paz41@email.com','pass041','Perú','Activo'),
('Cristian','Aguilar','cristian.aguilar42@email.com','pass042','Ecuador','Activo'),
('Lorena','Mejía','lorena.mejia43@email.com','pass043','Colombia','Activo'),
('Tomás','Núñez','tomas.nunez44@email.com','pass044','Chile','Activo'),
('Marcos','Valdez','marcos.valdez45@email.com','pass045','Perú','Activo'),

('Rosa','Fuentes','rosa.fuentes46@email.com','pass046','México','Activo'),
('Adrián','Cabrera','adrian.cabrera47@email.com','pass047','Ecuador','Activo'),
('Paola','Suárez','paola.suarez48@email.com','pass048','Colombia','Activo'),
('Diego','Pinto','diego.pinto49@email.com','pass049','Chile','Activo'),
('Claudia','Rentería','claudia.renteria50@email.com','pass050','Perú','Activo');
GO

/*SUSCRIPCION*/

INSERT INTO Operacion.Suscripcion (tipoPlan, fechaInicio, fechaFin, estado, idUsuario)
VALUES
-- Activos Premium
('Premium','2026-01-01',NULL,'Activa',1),
('Premium','2026-02-10',NULL,'Activa',2),
('Premium','2026-03-05',NULL,'Activa',3),
('Premium','2026-01-20',NULL,'Activa',4),
('Premium','2026-02-15',NULL,'Activa',5),
('Premium','2026-03-01',NULL,'Activa',6),
('Premium','2026-03-12',NULL,'Activa',7),
('Premium','2026-02-28',NULL,'Activa',8),
('Premium','2026-01-18',NULL,'Activa',9),
('Premium','2026-03-03',NULL,'Activa',10),

-- Activos Free
('Free','2026-01-01',NULL,'Activa',11),
('Free','2026-02-01',NULL,'Activa',12),
('Free','2026-03-01',NULL,'Activa',13),
('Free','2026-02-15',NULL,'Activa',14),
('Free','2026-03-10',NULL,'Activa',15),
('Free','2026-01-25',NULL,'Activa',16),
('Free','2026-02-20',NULL,'Activa',17),
('Free','2026-03-08',NULL,'Activa',18),
('Free','2026-01-30',NULL,'Activa',19),
('Free','2026-02-12',NULL,'Activa',20),

-- Premium vencidas
('Premium','2025-10-01','2026-01-01','Vencida',21),
('Premium','2025-11-01','2026-02-01','Vencida',22),
('Premium','2025-12-01','2026-03-01','Vencida',23),
('Premium','2025-09-15','2026-01-15','Vencida',24),
('Premium','2025-10-20','2026-02-20','Vencida',25),

-- Free activos
('Free','2026-03-01',NULL,'Activa',26),
('Free','2026-03-05',NULL,'Activa',27),
('Free','2026-02-18',NULL,'Activa',28),
('Free','2026-01-22',NULL,'Activa',29),
('Free','2026-03-09',NULL,'Activa',30),

-- Premium activos
('Premium','2026-03-01',NULL,'Activa',31),
('Premium','2026-02-14',NULL,'Activa',32),
('Premium','2026-03-03',NULL,'Activa',33),
('Premium','2026-01-11',NULL,'Activa',34),
('Premium','2026-02-25',NULL,'Activa',35),

-- Free activos
('Free','2026-03-01',NULL,'Activa',36),
('Free','2026-02-10',NULL,'Activa',37),
('Free','2026-01-30',NULL,'Activa',38),
('Free','2026-03-02',NULL,'Activa',39),
('Free','2026-02-19',NULL,'Activa',40),

-- Premium activos recientes
('Premium','2026-04-01',NULL,'Activa',41),
('Premium','2026-04-02',NULL,'Activa',42),
('Premium','2026-04-03',NULL,'Activa',43),
('Premium','2026-04-04',NULL,'Activa',44),
('Premium','2026-04-05',NULL,'Activa',45),

-- Free recientes
('Free','2026-04-01',NULL,'Activa',46),
('Free','2026-04-02',NULL,'Activa',47),
('Free','2026-04-03',NULL,'Activa',48),
('Free','2026-04-04',NULL,'Activa',49),
('Free','2026-04-05',NULL,'Activa',50);
GO

/*PLAYLISTS*/

INSERT INTO Operacion.Playlist (nombre, descripcion, tipoVisibilidad, idUsuario)
VALUES
('Modo Perreo', 'Reguetón y urbano latino para fiestas.', 'publica', 1),
('Chill de Noche', 'Canciones tranquilas para escuchar de noche.', 'privada', 1),

('Para Estudiar', 'Música suave para concentración.', 'privada', 2),
('Top Hits Latinoamérica', 'Canciones populares de la región.', 'publica', 3),
('Gym Motivation', 'Música energética para entrenar.', 'publica', 4),
('Pop Internacional', 'Pop actual y canciones globales.', 'publica', 5),

('Road Trip', 'Canciones para viajes largos.', 'publica', 6),
('Domingo Relax', 'Música tranquila para descansar.', 'privada', 7),
('Urbano Ecuador', 'Urbano latino escuchado en Ecuador.', 'publica', 8),
('Fiesta con Amigos', 'Playlist para reuniones y fiestas.', 'publica', 9),

('Rock Clásico', 'Rock histórico y canciones icónicas.', 'publica', 10),
('Pop en Inglés', 'Pop internacional moderno.', 'publica', 11),
('Sad Songs', 'Canciones para momentos emocionales.', 'privada', 12),
('Electro Vibes', 'Electrónica y beats para animarse.', 'publica', 13),
('Trap Latino', 'Trap y urbano latino actual.', 'publica', 14),

('Café y Música', 'Canciones suaves para trabajar o leer.', 'privada', 15),
('Hits del Momento', 'Canciones tendencia tipo charts.', 'publica', 16),
('Reguetón Viejo y Nuevo', 'Mezcla de clásicos y canciones actuales.', 'publica', 17),
('Mañanas Productivas', 'Música para iniciar el día con energía.', 'privada', 18),
('Noches de Manejo', 'Canciones para manejar de noche.', 'publica', 19),

('Latino Mix', 'Pop latino, urbano y reguetón.', 'publica', 20),
('Workout Intenso', 'Canciones fuertes para entrenamiento.', 'publica', 21),
('Acústicas Favoritas', 'Versiones suaves y canciones acústicas.', 'privada', 22),
('Mood Feliz', 'Canciones positivas y alegres.', 'publica', 23),
('Para Llorar', 'Baladas y canciones melancólicas.', 'privada', 24),

('Fiesta Latina', 'Canciones latinas para bailar.', 'publica', 25),
('Focus Mode', 'Música para concentración profunda.', 'privada', 26),
('Indie y Alternativo', 'Sonidos alternativos y modernos.', 'publica', 27),
('Clásicos de Siempre', 'Canciones que nunca pasan de moda.', 'publica', 28),
('Mix Personal', 'Canciones favoritas del usuario.', 'privada', 29),

('Energía Total', 'Música para subir el ánimo.', 'publica', 30),
('Viernes en la Noche', 'Playlist para empezar el fin de semana.', 'publica', 31),
('Relax Pop', 'Pop suave y canciones tranquilas.', 'privada', 32),
('Rap y Hip Hop', 'Rap internacional y urbano.', 'publica', 33),
('Hits Colombia', 'Canciones populares en Colombia.', 'publica', 34),

('Hits Ecuador', 'Canciones populares entre usuarios de Ecuador.', 'publica', 35),
('Hits Perú', 'Canciones populares en Perú.', 'publica', 36),
('Pop Femenino', 'Artistas femeninas de pop y R&B.', 'publica', 37),
('Rock Alternativo', 'Rock alternativo y bandas modernas.', 'publica', 38),
('Dance Party', 'Pop bailable y electrónica.', 'publica', 39),

('Música para Programar', 'Canciones para codificar y concentrarse.', 'privada', 40),
('Tarde de Café', 'Canciones suaves para una tarde tranquila.', 'privada', 41),
('Top Global', 'Canciones internacionales más escuchadas.', 'publica', 42),
('Latin Urban Flow', 'Urbano latino moderno.', 'publica', 43),
('Old But Gold', 'Clásicos internacionales.', 'publica', 44),

('Canciones Favoritas', 'Selección personal de canciones guardadas.', 'privada', 45),
('R&B Nights', 'R&B para escuchar de noche.', 'publica', 46),
('Electronic Drive', 'Electrónica para manejar.', 'publica', 47),
('Pop Rock Mix', 'Pop rock y canciones alternativas.', 'publica', 48),
('Domingo Familiar', 'Canciones para escuchar en casa.', 'privada', 49),

('Mi Playlist Principal', 'Playlist principal del usuario.', 'privada', 50),

-- playlists extra para usuarios más activos
('Reguetón para el Gym', 'Urbano latino para entrenar.', 'publica', 3),
('Favoritas 2026', 'Canciones más escuchadas del año.', 'privada', 6),
('After Office', 'Música para después del trabajo o clases.', 'publica', 9),
('Para Viajar', 'Canciones para carretera y avión.', 'publica', 12),
('Noche Urbana', 'Reguetón, trap y urbano latino.', 'publica', 18),
('Pop Chill', 'Pop tranquilo para relajarse.', 'privada', 22),
('Hits Virales', 'Canciones virales de redes sociales.', 'publica', 31),
('Modo Concentración', 'Playlist para estudiar o trabajar.', 'privada', 40),
('Latino Premium', 'Selección latina para usuarios activos.', 'publica', 42),
('Internacional Mix', 'Pop, rock y electrónica internacional.', 'publica', 47);
GO

/*PAGOS*/
INSERT INTO Operacion.Pago (monto, metodoPago, resultado, idSuscripcion)
VALUES
-- Premium activos 1 al 10
(9.99, 'Tarjeta de Crédito', 'Aprobado', 1),
(9.99, 'Paypal', 'Aprobado', 2),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 3),
(9.99, 'Paypal', 'Aprobado', 4),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 5),
(9.99, 'Paypal', 'Aprobado', 6),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 7),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 8),
(9.99, 'Paypal', 'Aprobado', 9),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 10),

-- Suscripciones vencidas 21 al 25
(9.99, 'Tarjeta de Crédito', 'Aprobado', 21),
(9.99, 'Paypal', 'Aprobado', 22),
(9.99, 'Tarjeta de Crédito', 'Fallido', 23),
(9.99, 'Tarjeta de Crédito', 'Fallido', 24),
(9.99, 'Paypal', 'Fallido', 25),

-- Premium activos 31 al 35
(9.99, 'Tarjeta de Crédito', 'Aprobado', 31),
(9.99, 'Paypal', 'Aprobado', 32),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 33),
(9.99, 'Paypal', 'Aprobado', 34),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 35),

-- Premium recientes 41 al 45
(9.99, 'Paypal', 'Aprobado', 41),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 42),
(9.99, 'Paypal', 'Aprobado', 43),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 44),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 45),

-- Pagos adicionales de renovación mensual
(9.99, 'Tarjeta de Crédito', 'Aprobado', 1),
(9.99, 'Paypal', 'Aprobado', 3),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 5),
(9.99, 'Paypal', 'Aprobado', 7),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 9),

(9.99, 'Tarjeta de Crédito', 'Aprobado', 31),
(9.99, 'Paypal', 'Aprobado', 32),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 33),
(9.99, 'Paypal', 'Aprobado', 34),
(9.99, 'Tarjeta de Crédito', 'Aprobado', 35);
GO


/*REPRODUCCIONES*/

INSERT INTO Operacion.Reproduccion (tiempoEscuchado, paisOrigen, idUsuario, idCancion)
SELECT 
    V.tiempoEscuchado,
    V.paisOrigen,
    V.idUsuario,
    C.idCancion
FROM
(
    VALUES
    ('00:04:03','Ecuador',1,'Tití Me Preguntó'),
    ('00:02:58','Ecuador',2,'Me Porto Bonito'),
    ('00:03:30','Colombia',3,'Provenza'),
    ('00:03:20','Perú',4,'Hawái'),
    ('00:03:23','Ecuador',5,'Levitating'),
    ('00:03:03','Chile',6,'Don’t Start Now'),
    ('00:03:53','México',7,'Shape of You'),
    ('00:04:23','Ecuador',8,'Perfect'),
    ('00:03:20','Colombia',9,'Blinding Lights'),
    ('00:03:35','Perú',10,'Save Your Tears'),

    ('00:03:20','Ecuador',11,'Anti-Hero'),
    ('00:03:19','México',12,'God’s Plan'),
    ('00:03:46','Colombia',13,'24K Magic'),
    ('00:03:43','Perú',14,'Bodak Yellow'),
    ('00:03:31','Ecuador',15,'Attention'),
    ('00:03:31','Chile',16,'Cheap Thrills'),
    ('00:03:44','Colombia',17,'Easy On Me'),
    ('00:05:40','Ecuador',18,'Sign of the Times'),
    ('00:04:38','Perú',19,'Break My Soul'),
    ('00:03:11','México',20,'About Damn Time'),

    ('00:04:58','Ecuador',21,'Happier Than Ever'),
    ('00:03:02','Colombia',22,'Rain On Me'),
    ('00:03:30','Perú',23,'Godzilla'),
    ('00:02:57','Ecuador',24,'HUMBLE.'),
    ('00:05:55','Chile',25,'Bohemian Rhapsody'),
    ('00:04:20','México',26,'Come Together'),
    ('00:02:36','Ecuador',27,'Unholy'),
    ('00:03:02','Colombia',28,'Someone You Loved'),
    ('00:03:37','Perú',29,'BZRP Music Sessions #53'),
    ('00:02:52','Ecuador',30,'Wapo Traketero'),

    ('00:02:45','Ecuador',31,'Dance Crip'),
    ('00:03:22','Colombia',32,'She Don’t Give a FO'),
    ('00:04:18','Perú',33,'Secreto'),
    ('00:03:38','Ecuador',34,'Caramelo'),
    ('00:03:09','Chile',35,'Tacones Rojos'),
    ('00:03:25','México',36,'Ya Me Enteré'),
    ('00:03:55','Ecuador',37,'Girls Like You'),
    ('00:03:24','Colombia',38,'Believer'),
    ('00:03:35','Perú',39,'Circles'),
    ('00:02:52','Ecuador',40,'Woman'),

    ('00:06:09','Ecuador',41,'Get Lucky'),
    ('00:03:50','Colombia',42,'Starboy Legacy'),
    ('00:02:58','Perú',43,'Me Porto Bonito'),
    ('00:04:03','Ecuador',44,'Tití Me Preguntó'),
    ('00:03:37','Chile',45,'BZRP Music Sessions #53'),
    ('00:03:20','México',46,'Blinding Lights'),
    ('00:03:23','Ecuador',47,'Levitating'),
    ('00:03:53','Colombia',48,'Shape of You'),
    ('00:03:24','Perú',49,'Believer'),
    ('00:02:38','Ecuador',50,'Sunflower'),

    ('00:03:28','Ecuador',1,'Kiss Me More'),
    ('00:05:37','Colombia',2,'Instant Crush'),
    ('00:03:42','Perú',3,'After Dark Legacy'),
    ('00:02:51','Ecuador',4,'Normal'),
    ('00:02:36','Chile',5,'Feliz Cumpleaños Ferxxo'),
    ('00:02:30','México',6,'Rojo'),
    ('00:02:37','Ecuador',7,'Amarillo'),
    ('00:03:16','Colombia',8,'Chantaje'),
    ('00:03:45','Perú',9,'Me Enamoré'),
    ('00:03:29','Ecuador',10,'Favorito'),

    ('00:02:58','Ecuador',11,'Tutu'),
    ('00:03:31','Colombia',12,'Tan Enamorados'),
    ('00:03:52','Perú',13,'Por Amarte Así'),
    ('00:03:31','Ecuador',14,'Higher Power'),
    ('00:03:46','Chile',15,'My Universe'),
    ('00:04:05','México',16,'Titanium'),
    ('00:03:18','Ecuador',17,'Say My Name'),
    ('00:03:22','Colombia',18,'Lavender Haze'),
    ('00:03:38','Perú',19,'In My Feelings'),
    ('00:02:52','Ecuador',20,'Positions'),

    ('00:02:53','Ecuador',21,'34+35'),
    ('00:03:26','Colombia',22,'That’s What I Like'),
    ('00:04:13','Perú',23,'I Like It'),
    ('00:03:18','Ecuador',24,'How Long'),
    ('00:03:37','Chile',25,'Unstoppable'),
    ('00:03:45','México',26,'Oh My God'),
    ('00:02:56','Ecuador',27,'Kiwi'),
    ('00:03:45','Colombia',28,'Cuff It'),
    ('00:03:07','Perú',29,'2 Be Loved'),
    ('00:02:54','Ecuador',30,'Therefore I Am'),

    ('00:03:13','Ecuador',31,'Stupid Love'),
    ('00:05:38','Colombia',32,'Darkness'),
    ('00:03:05','Perú',33,'DNA.'),
    ('00:03:38','Ecuador',34,'Love of My Life'),
    ('00:03:05','Chile',35,'Here Comes the Sun'),
    ('00:03:49','México',36,'I’m Not Here To Make Friends'),
    ('00:03:35','Ecuador',37,'Before You Go'),
    ('00:03:18','Colombia',38,'BZRP Music Sessions #52'),
    ('00:02:43','Perú',39,'Colocao'),
    ('00:03:01','Ecuador',40,'Feel Me??'),

    ('00:02:44','Ecuador',41,'Goteo'),
    ('00:05:01','Colombia',42,'China'),
    ('00:03:35','Perú',43,'Del Mar'),
    ('00:03:15','Ecuador',44,'Pareja del Año'),
    ('00:03:39','Chile',45,'Creo en Ti'),
    ('00:03:19','México',46,'What Lovers Do'),
    ('00:03:07','Ecuador',47,'Thunder'),
    ('00:02:38','Colombia',48,'Sunflower'),
    ('00:03:28','Perú',49,'Kiss Me More'),
    ('00:06:09','Ecuador',50,'Get Lucky')
) AS V(tiempoEscuchado, paisOrigen, idUsuario, tituloCancion)
INNER JOIN Catalogo.Cancion C
    ON C.titulo = V.tituloCancion;
GO

/*REGALIAS*/
INSERT INTO Operacion.Regalia (monto, fechaCalculo, idReproduccion, idCancion, idArtista)
SELECT 
    ROUND(0.0035 + (RAND(CHECKSUM(NEWID())) * 0.002), 4) AS monto, -- rango 0.0035 - 0.0055
    GETDATE() AS fechaCalculo,
    R.idReproduccion,
    C.idCancion,
    A.idArtista
FROM Operacion.Reproduccion R
INNER JOIN Catalogo.Cancion C
    ON R.idCancion = C.idCancion
INNER JOIN Catalogo.Album AL
    ON C.idAlbum = AL.idAlbum
INNER JOIN Catalogo.Artista A
    ON AL.idArtista = A.idArtista;
GO

/*CANCION - GENERO */

INSERT INTO Operacion.Cancion_Genero (idCancion, idGenero)
SELECT 
    C.idCancion,
    CASE 
        WHEN C.idCancion % 5 = 0 THEN 1  -- Reguetón
        WHEN C.idCancion % 5 = 1 THEN 5  -- Pop
        WHEN C.idCancion % 5 = 2 THEN 9  -- Hip Hop
        WHEN C.idCancion % 5 = 3 THEN 10 -- Electrónica
        ELSE 6                           -- Rock
    END
FROM Catalogo.Cancion C;

INSERT INTO Operacion.Cancion_Genero (idCancion, idGenero)
SELECT 
    C.idCancion,
    CASE 
        WHEN C.idCancion % 3 = 0 THEN 2  -- Pop Latino
        WHEN C.idCancion % 3 = 1 THEN 3  -- Urbano Latino
        ELSE 8                           -- R&B
    END
FROM Catalogo.Cancion C;
GO

/* Canción - Playlist */

INSERT INTO Operacion.Cancion_Playlist (idCancion, idPlaylist)
SELECT 
    C.idCancion,
    P.idPlaylist
FROM Catalogo.Cancion C
INNER JOIN Operacion.Playlist P
    ON
    (
        -- Playlists urbanas / reguetón
        P.nombre IN ('Modo Perreo', 'Reguetón Viejo y Nuevo', 'Trap Latino', 'Latin Urban Flow', 'Noche Urbana', 'Reguetón para el Gym')
        AND C.titulo IN (
            'Tití Me Preguntó','Me Porto Bonito','La Inocente','Mbappe','Coco Chanel',
            'La Jumpa','Provenza','Hawái','Normal','Feliz Cumpleaños Ferxxo',
            'Secreto','China','Caramelo','Goteo'
        )
    )
    OR
    (
        -- Playlists pop / internacional
        P.nombre IN ('Pop Internacional', 'Pop en Inglés', 'Pop Chill', 'Pop Femenino', 'Top Global', 'Internacional Mix')
        AND C.titulo IN (
            'Levitating','Don’t Start Now','Shape of You','Perfect','Anti-Hero',
            'Lavender Haze','Positions','34+35','Easy On Me','Oh My God',
            'Sign of the Times','Kiwi','Break My Soul','Cuff It','Woman','Kiss Me More'
        )
    )
    OR
    (
        -- Playlists de entrenamiento
        P.nombre IN ('Gym Motivation', 'Workout Intenso', 'Energía Total')
        AND C.titulo IN (
            'Believer','Thunder','Titanium','Say My Name','Blinding Lights',
            'Save Your Tears','24K Magic','That’s What I Like','Godzilla','HUMBLE.',
            'DNA.','Girls Like You','What Lovers Do'
        )
    )
    OR
    (
        -- Playlists chill / estudio
        P.nombre IN ('Chill de Noche', 'Para Estudiar', 'Café y Música', 'Focus Mode', 'Modo Concentración', 'Música para Programar')
        AND C.titulo IN (
            'Perfect','Easy On Me','Someone You Loved','Before You Go','Love of My Life',
            'Here Comes the Sun','Save Your Tears','Instant Crush','After Dark Legacy',
            'Favorito','Tutu'
        )
    )
    OR
    (
        -- Playlists rock / clásicos
        P.nombre IN ('Rock Clásico', 'Rock Alternativo', 'Clásicos de Siempre', 'Old But Gold', 'Pop Rock Mix')
        AND C.titulo IN (
            'Bohemian Rhapsody','Love of My Life','Come Together','Here Comes the Sun',
            'Believer','Thunder','Girls Like You','What Lovers Do'
        )
    )
    OR
    (
        -- Playlists electrónicas / dance
        P.nombre IN ('Electro Vibes', 'Dance Party', 'Electronic Drive')
        AND C.titulo IN (
            'Get Lucky','Instant Crush','Titanium','Say My Name','Rain On Me',
            'Stupid Love','Levitating','Don’t Start Now','BZRP Music Sessions #53',
            'BZRP Music Sessions #52'
        )
    )
    OR
    (
        -- Playlists latinas / regionales
        P.nombre IN ('Top Hits Latinoamérica', 'Latino Mix', 'Fiesta Latina', 'Hits Ecuador', 'Hits Colombia', 'Hits Perú', 'Latino Premium')
        AND C.titulo IN (
            'Tití Me Preguntó','Me Porto Bonito','Provenza','Hawái','Chantaje',
            'Me Enamoré','Tacones Rojos','Pareja del Año','Ya Me Enteré','Creo en Ti',
            'BZRP Music Sessions #53','BZRP Music Sessions #52','Wapo Traketero','Colocao'
        )
    )
    OR
    (
        -- Playlists emocionales
        P.nombre IN ('Sad Songs', 'Para Llorar', 'Acústicas Favoritas', 'Relax Pop', 'Domingo Relax', 'Tarde de Café')
        AND C.titulo IN (
            'Easy On Me','Someone You Loved','Before You Go','Perfect','Love of My Life',
            'Oh My God','Sign of the Times','Save Your Tears','Unholy','Happier Than Ever'
        )
    )
    OR
    (
        -- Playlists generales
        P.nombre IN ('Mis Favoritas', 'Canciones Favoritas', 'Mi Playlist Principal', 'Hits del Momento', 'Hits Virales', 'Favoritas 2026')
        AND C.numReproducciones >= 2000000
    );
GO

/* Canciones favoritas / guardadas por usuario */

INSERT INTO Operacion.Cancion_Usuario (idUsuario, idCancion)
SELECT DISTINCT
    U.idUsuario,
    C.idCancion
FROM Operacion.Usuario U
INNER JOIN Catalogo.Cancion C
    ON
    (
        -- Usuarios 1 al 10: urbano latino / reguetón
        U.idUsuario BETWEEN 1 AND 10
        AND C.titulo IN (
            'Tití Me Preguntó','Me Porto Bonito','La Inocente','Mbappe','Coco Chanel',
            'La Jumpa','Provenza','Hawái','Normal','Feliz Cumpleaños Ferxxo',
            'Secreto','China','Caramelo','Goteo'
        )
    )
    OR
    (
        -- Usuarios 11 al 20: pop internacional
        U.idUsuario BETWEEN 11 AND 20
        AND C.titulo IN (
            'Levitating','Don’t Start Now','Shape of You','Perfect','Anti-Hero',
            'Lavender Haze','Positions','34+35','Easy On Me','Oh My God',
            'Sign of the Times','Kiwi'
        )
    )
    OR
    (
        -- Usuarios 21 al 30: rock, clásicos y emocional
        U.idUsuario BETWEEN 21 AND 30
        AND C.titulo IN (
            'Bohemian Rhapsody','Love of My Life','Come Together','Here Comes the Sun',
            'Someone You Loved','Before You Go','Easy On Me','Perfect',
            'Happier Than Ever','Save Your Tears'
        )
    )
    OR
    (
        -- Usuarios 31 al 40: gym / electrónica / hip hop
        U.idUsuario BETWEEN 31 AND 40
        AND C.titulo IN (
            'Believer','Thunder','Titanium','Say My Name','Blinding Lights',
            'Godzilla','HUMBLE.','DNA.','Get Lucky','Instant Crush',
            'BZRP Music Sessions #53','BZRP Music Sessions #52'
        )
    )
    OR
    (
        -- Usuarios 41 al 50: mezcla de hits globales
        U.idUsuario BETWEEN 41 AND 50
        AND C.numReproducciones >= 2500000
    );
GO

/* Álbumes guardados */

INSERT INTO Operacion.Usuario_Album (idUsuario, idAlbum)
SELECT DISTINCT
    U.idUsuario,
    A.idAlbum
FROM Operacion.Usuario U
INNER JOIN Catalogo.Album A
    ON
    (
        -- Usuarios 1–10 → urbano latino
        U.idUsuario BETWEEN 1 AND 10
        AND A.titulo IN (
            'Un Verano Sin Ti','YHLQMDLG','Microdosis','3MEN2 KBRN',
            'Sr. Santos','Mañana Será Bonito','Feliz Cumpleaños Ferxxo',
            'Colores','Papi Juancho'
        )
    )
    OR
    (
        -- Usuarios 11–20 → pop internacional
        U.idUsuario BETWEEN 11 AND 20
        AND A.titulo IN (
            'Future Nostalgia','Divide','Midnights','Scorpion',
            'After Hours','Positions','30'
        )
    )
    OR
    (
        -- Usuarios 21–30 → clásicos / emocional
        U.idUsuario BETWEEN 21 AND 30
        AND A.titulo IN (
            'A Night at the Opera','Abbey Road','Gloria',
            'Divinely Uninspired','Harry Styles'
        )
    )
    OR
    (
        -- Usuarios 31–40 → electrónica / hip hop
        U.idUsuario BETWEEN 31 AND 40
        AND A.titulo IN (
            'Music to Be Murdered By','DAMN','7',
            'Random Access Memories','BZRP Music Sessions'
        )
    )
    OR
    (
        -- Usuarios 41–50 → mixto popular
        U.idUsuario BETWEEN 41 AND 50
        AND A.idAlbum % 2 = 0 -- variedad automática
    );
GO

/* Artistas seguidos */

INSERT INTO Operacion.Usuario_Artista (idUsuario, idArtista)
SELECT DISTINCT
    U.idUsuario,
    A.idArtista
FROM Operacion.Usuario U
INNER JOIN Catalogo.Artista A
    ON
    (
        -- Usuarios 1–10 → urbano latino
        U.idUsuario BETWEEN 1 AND 10
        AND A.nombreArtistico IN (
            'Bad Bunny','Mora','Eladio Carrión','Arcángel',
            'Karol G','Feid','J Balvin','Maluma','Anuel AA','Ozuna'
        )
    )
    OR
    (
        -- Usuarios 11–20 → pop internacional
        U.idUsuario BETWEEN 11 AND 20
        AND A.nombreArtistico IN (
            'Dua Lipa','Ed Sheeran','Taylor Swift','Ariana Grande',
            'The Weeknd','Charlie Puth','Sia','Adele'
        )
    )
    OR
    (
        -- Usuarios 21–30 → clásicos / emocional
        U.idUsuario BETWEEN 21 AND 30
        AND A.nombreArtistico IN (
            'Queen','The Beatles','Sam Smith','Lewis Capaldi','Harry Styles'
        )
    )
    OR
    (
        -- Usuarios 31–40 → hip hop / electrónica
        U.idUsuario BETWEEN 31 AND 40
        AND A.nombreArtistico IN (
            'Eminem','Kendrick Lamar','Drake','David Guetta',
            'Daft Punk','Bizarrap'
        )
    )
    OR
    (
        -- Usuarios 41–50 → mezcla global
        U.idUsuario BETWEEN 41 AND 50
        AND A.idArtista % 2 = 0
    );
GO

/* 9. CONSULTAS BASICAS Y AVANZADAS */

-- INNER JOIN: canciones con su album, artista y discografica
SELECT 
    C.idCancion,
    C.titulo AS Cancion,
    AL.titulo AS Album,
    AR.nombreArtistico AS Artista,
    D.nombreDiscografica AS Discografica
FROM Catalogo.Cancion C
INNER JOIN Catalogo.Album AL ON C.idAlbum = AL.idAlbum
INNER JOIN Catalogo.Artista AR ON AL.idArtista = AR.idArtista
INNER JOIN Catalogo.Discografica D ON AR.idDiscografica = D.idDiscografica
ORDER BY AR.nombreArtistico, C.titulo;
GO

-- LEFT JOIN: usuarios y sus playlists
SELECT
    U.idUsuario,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    P.nombre AS Playlist,
    P.tipoVisibilidad
FROM Operacion.Usuario U
LEFT JOIN Operacion.Playlist P ON U.idUsuario = P.idUsuario
ORDER BY Usuario;
GO

-- Suscripciones por usuario
SELECT
    U.idUsuario,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    U.email,
    S.idSuscripcion,
    S.tipoPlan,
    S.fechaInicio,
    S.fechaFin,
    S.estado
FROM Operacion.Usuario U
INNER JOIN Operacion.Suscripcion S ON U.idUsuario = S.idUsuario
ORDER BY U.idUsuario;
GO

-- Pagos obteniendo el usuario por medio de la suscripcion
SELECT
    P.idPago,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    S.tipoPlan,
    S.estado AS EstadoSuscripcion,
    P.monto,
    P.metodoPago,
    P.resultado,
    P.fechaPago
FROM Operacion.Pago P
INNER JOIN Operacion.Suscripcion S ON P.idSuscripcion = S.idSuscripcion
INNER JOIN Operacion.Usuario U ON S.idUsuario = U.idUsuario
ORDER BY P.fechaPago DESC;
GO

-- GROUP BY + HAVING: artistas con mas reproducciones reales
SELECT
    AR.nombreArtistico,
    COUNT(R.idReproduccion) AS TotalReproducciones
FROM Operacion.Reproduccion R
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
INNER JOIN Catalogo.Album AL ON C.idAlbum = AL.idAlbum
INNER JOIN Catalogo.Artista AR ON AL.idArtista = AR.idArtista
GROUP BY AR.nombreArtistico
HAVING COUNT(R.idReproduccion) > 0
ORDER BY TotalReproducciones DESC;
GO

-- CASE: clasificar usuarios segun su suscripcion activa
SELECT
    U.idUsuario,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    S.tipoPlan,
    CASE
        WHEN S.tipoPlan = 'Premium' THEN 'Usuario de pago'
        WHEN S.tipoPlan = 'Familiar' THEN 'Usuario de pago familiar'
        WHEN S.tipoPlan = 'Free' THEN 'Usuario gratuito'
        ELSE 'Sin clasificacion'
    END AS Clasificacion
FROM Operacion.Usuario U
INNER JOIN Operacion.Suscripcion S ON U.idUsuario = S.idUsuario
WHERE S.estado = 'Activa';
GO

-- Subconsulta IN: canciones guardadas por usuarios
SELECT 
    C.idCancion,
    C.titulo
FROM Catalogo.Cancion C
WHERE C.idCancion IN
(
    SELECT CU.idCancion
    FROM Operacion.Cancion_Usuario CU
);
GO

-- Subconsulta escalar: canciones por encima del promedio de reproducciones registradas
SELECT
    C.titulo,
    COUNT(R.idReproduccion) AS TotalEscuchas
FROM Catalogo.Cancion C
LEFT JOIN Operacion.Reproduccion R ON C.idCancion = R.idCancion
GROUP BY C.titulo
HAVING COUNT(R.idReproduccion) >
(
    SELECT AVG(TotalReproducciones * 1.0)
    FROM
    (
        SELECT COUNT(R2.idReproduccion) AS TotalReproducciones
        FROM Catalogo.Cancion C2
        LEFT JOIN Operacion.Reproduccion R2 ON C2.idCancion = R2.idCancion
        GROUP BY C2.idCancion
    ) AS Promedios
);
GO

-- Funciones escalares: datos de canciones y estimacion de regalia
SELECT
    C.titulo,
    UPPER(C.titulo) AS TituloMayuscula,
    LEFT(C.titulo, 3) AS Abreviatura,
    C.numReproducciones,
    ROUND(C.numReproducciones * 0.004, 2) AS RegaliaEstimada
FROM Catalogo.Cancion C;
GO

-- Funciones de fecha: renovacion estimada de pagos
SELECT
    P.idPago,
    P.fechaPago,
    DATEADD(DAY, 30, P.fechaPago) AS FechaRenovacionEstimada,
    P.resultado
FROM Operacion.Pago P;
GO

-- Top canciones mas escuchadas
SELECT TOP 10
    C.titulo AS Cancion,
    COUNT(R.idReproduccion) AS TotalEscuchas
FROM Operacion.Reproduccion R
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
GROUP BY C.titulo
ORDER BY TotalEscuchas DESC;
GO

-- Top canciones mas guardadas por usuarios
SELECT TOP 10
    C.titulo AS Cancion,
    COUNT(CU.idUsuario) AS VecesGuardada
FROM Operacion.Cancion_Usuario CU
INNER JOIN Catalogo.Cancion C ON CU.idCancion = C.idCancion
GROUP BY C.titulo
ORDER BY VecesGuardada DESC;
GO

-- Reporte: top canciones mas escuchadas por usuario
SELECT
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    C.titulo AS Cancion,
    COUNT(R.idReproduccion) AS TotalEscuchas
FROM Operacion.Reproduccion R
INNER JOIN Operacion.Usuario U ON R.idUsuario = U.idUsuario
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
GROUP BY U.primerNombre + ' ' + U.primerApellido, C.titulo
ORDER BY Usuario, TotalEscuchas DESC;
GO

-- Reporte: paises donde mas se escucha cada artista
SELECT
    AR.nombreArtistico AS Artista,
    R.paisOrigen,
    COUNT(R.idReproduccion) AS TotalEscuchas
FROM Operacion.Reproduccion R
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
INNER JOIN Catalogo.Album AL ON C.idAlbum = AL.idAlbum
INNER JOIN Catalogo.Artista AR ON AL.idArtista = AR.idArtista
GROUP BY AR.nombreArtistico, R.paisOrigen
ORDER BY AR.nombreArtistico, TotalEscuchas DESC;
GO

-- Reporte: regalias generadas por artista
SELECT
    AR.nombreArtistico AS Artista,
    COUNT(RG.idRegalia) AS TotalRegaliasGeneradas,
    SUM(RG.monto) AS MontoTotalRegalias
FROM Operacion.Regalia RG
INNER JOIN Catalogo.Artista AR ON RG.idArtista = AR.idArtista
GROUP BY AR.nombreArtistico
ORDER BY MontoTotalRegalias DESC;
GO

-- Reporte: ingresos por pagos aprobados
SELECT
    S.tipoPlan,
    COUNT(P.idPago) AS TotalPagosAprobados,
    SUM(P.monto) AS IngresoTotal
FROM Operacion.Pago P
INNER JOIN Operacion.Suscripcion S ON P.idSuscripcion = S.idSuscripcion
WHERE P.resultado = 'Aprobado'
GROUP BY S.tipoPlan
ORDER BY IngresoTotal DESC;
GO

-- UNION: canciones favoritas y artistas seguidos de un usuario
SELECT
    U.idUsuario,
    'Cancion favorita' AS TipoRelacion,
    C.titulo AS Descripcion
FROM Operacion.Cancion_Usuario CU
INNER JOIN Operacion.Usuario U ON CU.idUsuario = U.idUsuario
INNER JOIN Catalogo.Cancion C ON CU.idCancion = C.idCancion
WHERE U.idUsuario = 1

UNION

SELECT
    U.idUsuario,
    'Artista seguido' AS TipoRelacion,
    A.nombreArtistico AS Descripcion
FROM Operacion.Usuario_Artista UA
INNER JOIN Operacion.Usuario U ON UA.idUsuario = U.idUsuario
INNER JOIN Catalogo.Artista A ON UA.idArtista = A.idArtista
WHERE U.idUsuario = 1;
GO

/* 10. VISTAS */

CREATE OR ALTER VIEW Reportes.v_ReproduccionesPorArtista
AS
SELECT
    AR.idArtista,
    AR.nombreArtistico,
    COUNT(R.idReproduccion) AS totalReproducciones
FROM Catalogo.Artista AR
INNER JOIN Catalogo.Album AL ON AR.idArtista = AL.idArtista
INNER JOIN Catalogo.Cancion C ON AL.idAlbum = C.idAlbum
LEFT JOIN Operacion.Reproduccion R ON C.idCancion = R.idCancion
GROUP BY AR.idArtista, AR.nombreArtistico;
GO

SELECT * FROM Reportes.v_ReproduccionesPorArtista;
GO

CREATE OR ALTER VIEW Reportes.v_PagosAprobados
AS
SELECT
    P.idPago,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    S.tipoPlan,
    P.monto,
    P.metodoPago,
    P.fechaPago
FROM Operacion.Pago P
INNER JOIN Operacion.Suscripcion S ON P.idSuscripcion = S.idSuscripcion
INNER JOIN Operacion.Usuario U ON S.idUsuario = U.idUsuario
WHERE P.resultado = 'Aprobado';
GO

SELECT * FROM Reportes.v_ReproduccionesPorArtista
GO

CREATE OR ALTER VIEW Reportes.v_RegaliasPorArtista
AS
SELECT
    AR.idArtista,
    AR.nombreArtistico,
    COUNT(RG.idRegalia) AS totalRegalias,
    SUM(RG.monto) AS montoTotal
FROM Catalogo.Artista AR
INNER JOIN Operacion.Regalia RG ON AR.idArtista = RG.idArtista
GROUP BY AR.idArtista, AR.nombreArtistico;
GO

SELECT * FROM Reportes.v_RegaliasPorArtista
GO

CREATE OR ALTER VIEW Reportes.v_SuscripcionesActivas
AS
SELECT
    U.idUsuario,
    U.primerNombre + ' ' + U.primerApellido AS Usuario,
    U.email,
    S.idSuscripcion,
    S.tipoPlan,
    S.fechaInicio,
    S.fechaFin,
    S.estado
FROM Operacion.Usuario U
INNER JOIN Operacion.Suscripcion S ON U.idUsuario = S.idUsuario
WHERE S.estado = 'Activa';
GO

SELECT * FROM Reportes.v_SuscripcionesActivas
GO

CREATE OR ALTER VIEW Reportes.v_TopCanciones
AS
SELECT
    C.idCancion,
    C.titulo AS Cancion,
    COUNT(R.idReproduccion) AS totalEscuchas
FROM Catalogo.Cancion C
LEFT JOIN Operacion.Reproduccion R ON C.idCancion = R.idCancion
GROUP BY C.idCancion, C.titulo;
GO

SELECT * FROM Reportes.v_TopCanciones;
GO

--Canciones guardadas por usuarios de una discografica especifica
CREATE OR ALTER VIEW Reportes.vw_UsuarioArtista_Rimas
AS
SELECT
    UA.idUsuario,
    U.primerNombre,
    U.primerApellido,
    U.email,
    UA.idArtista,
    AR.nombreArtistico,
    D.nombreDiscografica
FROM Operacion.Usuario_Artista UA
INNER JOIN Operacion.Usuario U
    ON UA.idUsuario = U.idUsuario
INNER JOIN Catalogo.Artista AR
    ON UA.idArtista = AR.idArtista
INNER JOIN Catalogo.Discografica D
    ON AR.idDiscografica = D.idDiscografica
WHERE D.nombreDiscografica = 'Rimas Entertainment';
GO

/* Consultar vista antes de eliminar */
SELECT *
FROM Reportes.vw_UsuarioArtista_Rimas;
GO


/* 11. UPDATE Y DELETE */

-- UPDATE: cambiar plan de suscripcion activa del usuario 2
UPDATE Operacion.Suscripcion
SET tipoPlan = 'Premium'
WHERE idUsuario = 2
  AND estado = 'Activa';
GO

-- UPDATE: aumentar reproducciones registradas de canciones de un album existente
UPDATE Catalogo.Cancion
SET numReproducciones = numReproducciones + 100
WHERE idAlbum =
(
    SELECT idAlbum
    FROM Catalogo.Album
    WHERE titulo = 'Un Verano Sin Ti'
);
GO

-- DELETE simple: quitar una cancion guardada usando el primer registro existente
DELETE FROM Operacion.Cancion_Usuario
WHERE idUsuario = 2
  AND idCancion IN
  (
      SELECT TOP 1 idCancion
      FROM Operacion.Cancion_Usuario
      WHERE idUsuario = 2
  );
GO


-- DELETE con subconsulta: dejar de seguir artistas de una discografica especifica
DELETE FROM Operacion.Usuario_Artista
WHERE idArtista IN
(
    SELECT AR.idArtista
    FROM Catalogo.Artista AR
    INNER JOIN Catalogo.Discografica D ON AR.idDiscografica = D.idDiscografica
    WHERE D.nombreDiscografica = 'Rimas Entertainment'
);
GO

/* 12. VALIDACION FINAL */

SELECT * FROM Catalogo.Discografica;
SELECT * FROM Catalogo.Artista;
SELECT * FROM Catalogo.Album;
SELECT * FROM Catalogo.Genero;
SELECT * FROM Catalogo.Cancion;

SELECT * FROM Operacion.Usuario;
SELECT * FROM Operacion.Suscripcion;
SELECT * FROM Operacion.Playlist;
SELECT * FROM Operacion.Pago;
SELECT * FROM Operacion.Reproduccion;
SELECT * FROM Operacion.Regalia;

SELECT * FROM Operacion.Cancion_Genero;
SELECT * FROM Operacion.Cancion_Playlist;
SELECT * FROM Operacion.Cancion_Usuario;
SELECT * FROM Operacion.Usuario_Album;
SELECT * FROM Operacion.Usuario_Artista;
GO

--Parte 3
-- Procedimientos Almacenados: Integración con Python
-- Registrar una nueva reproducción y actualizar contador de la canción
CREATE PROCEDURE Operacion.usp_RegistrarReproduccion
    @idUsuario INT,
    @idCancion INT,
    @tiempoEscuchado TIME,
    @paisOrigen NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Insertar el registro de reproducción
        INSERT INTO Operacion.Reproduccion (tiempoEscuchado, paisOrigen, idUsuario, idCancion)
        VALUES (@tiempoEscuchado, @paisOrigen, @idUsuario, @idCancion);

        -- Actualizar el contador global en la tabla Cancion
        UPDATE Catalogo.Cancion 
        SET numReproducciones = numReproducciones + 1
        WHERE idCancion = @idCancion;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

EXEC Operacion.usp_RegistrarReproduccion 
    @idUsuario = 1, 
    @idCancion = 1, 
    @tiempoEscuchado = '00:03:45', 
    @paisOrigen = 'Ecuador';
GO

-- CONSULTA DE VALIDACIÓN
-- Esta consulta une las tablas exactas de tu esquema para confirmar el resultado
SELECT 
    R.idReproduccion,
    R.idUsuario,
    R.idCancion,
    R.tiempoEscuchado,
    R.paisOrigen,
    C.titulo AS Nombre_Cancion,
    C.numReproducciones AS Contador_Actualizado
FROM Operacion.Reproduccion R
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
WHERE R.idUsuario = 1 
  AND R.idCancion = 1;
GO


-- Procesar Pago y Activar Suscripción
CREATE PROCEDURE Operacion.usp_ProcesarPagoSuscripcion
    @idSuscripcion INT,
    @monto DECIMAL(10,2),
    @metodoPago NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Pago (monto, metodoPago, resultado, idSuscripcion)
    VALUES (@monto, @metodoPago, 'Aprobado', @idSuscripcion);

    -- Si el pago es exitoso, asegurar que la suscripción esté activa
    UPDATE Operacion.Suscripcion
    SET estado = 'Activa', fechaInicio = CAST(GETDATE() AS DATE)
    WHERE idSuscripcion = @idSuscripcion;
END;
GO

-- Ver estado inicial de la suscripción (ID 1)
-- Revisamos si está en 'Inactiva' o 'Pendiente' antes del pago
SELECT idSuscripcion, tipoPlan, estado, fechaInicio 
FROM Operacion.Suscripcion 
WHERE idSuscripcion = 1;

-- Ejecutar el procedimiento de pago
-- Usamos el monto y método de pago según tu lógica
EXEC Operacion.usp_ProcesarPagoSuscripcion 
    @idSuscripcion = 1, 
    @monto = 9.99, 
    @metodoPago = 'Tarjeta de Crédito';
GO

-- VALIDACIÓN FINAL
-- Verificamos que se creó el registro en Pago y se activó la Suscripción
SELECT 
    S.idSuscripcion,
    S.estado AS Estado_Suscripcion,
    S.fechaInicio AS Fecha_Activada,
    P.idPago,
    P.monto,
    P.metodoPago,
    P.resultado
FROM Operacion.Suscripcion S
INNER JOIN Operacion.Pago P ON S.idSuscripcion = P.idSuscripcion
WHERE S.idSuscripcion = 1
ORDER BY P.idPago DESC; -- Ver el último pago realizado
GO


-- Triggers
-- Validar que un usuario no tenga más de una suscripción activa
CREATE TRIGGER Operacion.trg_ValidarSuscripcionUnica
ON Operacion.Suscripcion
INSTEAD OF INSERT
AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM Operacion.Suscripcion s
        INNER JOIN inserted i ON s.idUsuario = i.idUsuario
        WHERE s.estado = 'Activa'
    )
    BEGIN
        RAISERROR ('El usuario ya tiene una suscripción activa.', 16, 1);
    END
    ELSE
    BEGIN
        INSERT INTO Operacion.Suscripcion (tipoPlan, fechaInicio, fechaFin, estado, idUsuario)
        SELECT tipoPlan, fechaInicio, fechaFin, estado, idUsuario FROM inserted;
    END
END;
GO

-- PREPARACIÓN: Ver estado actual de los usuarios
-- (Para la prueba usaremos un idUsuario que ya exista en tu tabla)
SELECT idUsuario, tipoPlan, estado 
FROM Operacion.Suscripcion 
WHERE idUsuario IN (1, 2);
GO

-- PRUEBA A: Intento de insertar una SEGUNDA suscripción activa (Debe fallar)
-- Si el usuario 1 ya tiene una suscripción 'Activa', el trigger disparará el RAISERROR
PRINT 'Probando inserción duplicada...';
BEGIN TRY
    INSERT INTO Operacion.Suscripcion (tipoPlan, fechaInicio, fechaFin, estado, idUsuario)
    VALUES ('Premium', CAST(GETDATE() AS DATE), '2026-12-31', 'Activa', 1);
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Mensaje_De_Error_Capturado;
END CATCH
GO

-- PRUEBA B: Inserción exitosa (Usuario con suscripción vencida o sin suscripción)
-- Primero nos aseguramos de que no tenga una activa o usamos un ID nuevo
PRINT 'Probando inserción válida...';
INSERT INTO Operacion.Suscripcion (tipoPlan, fechaInicio, fechaFin, estado, idUsuario)
VALUES ('Duo', CAST(GETDATE() AS DATE), '2026-12-31', 'Activa', 3); -- Usa un ID que no tenga suscripción activa
GO

-- CONSULTA DE RESULTADOS
SELECT 
    idSuscripcion, 
    idUsuario, 
    tipoPlan, 
    estado, 
    fechaInicio
FROM Operacion.Suscripcion
WHERE idUsuario IN (1, 3);
GO

-- Cálculo automático de regalías al insertar una reproducción
CREATE TRIGGER Operacion.trg_CalcularRegalia
ON Operacion.Reproduccion
AFTER INSERT
AS
BEGIN
    INSERT INTO Operacion.Regalia (monto, idReproduccion, idCancion, idArtista)
    SELECT 
        0.0050, -- Tarifa fija por reproducción (Regla de negocio)
        i.idReproduccion,
        i.idCancion,
        a.idArtista
    FROM inserted i
    INNER JOIN Catalogo.Cancion c ON i.idCancion = c.idCancion
    INNER JOIN Catalogo.Album alb ON c.idAlbum = alb.idAlbum
    INNER JOIN Catalogo.Artista a ON alb.idArtista = a.idArtista;
END;
GO

-- EJECUCIÓN: Insertamos una nueva reproducción
-- Esto disparará el trigger trg_CalcularRegalia
INSERT INTO Operacion.Reproduccion (tiempoEscuchado, paisOrigen, idUsuario, idCancion)
VALUES ('00:03:15', 'Ecuador', 1, 1);
GO

-- VALIDACIÓN: Consultamos la tabla de Regalías
-- El trigger debió insertar una fila aquí automáticamente
SELECT 
    RG.idRegalia,
    RG.monto AS Pago_Por_Stream,
    RG.idReproduccion,
    C.titulo AS Cancion
FROM Operacion.Regalia RG
INNER JOIN Operacion.Reproduccion R ON RG.idReproduccion = R.idReproduccion
INNER JOIN Catalogo.Cancion C ON R.idCancion = C.idCancion
INNER JOIN Catalogo.Album ALB ON C.idAlbum = ALB.idAlbum
INNER JOIN Catalogo.Artista A ON ALB.idArtista = A.idArtista
WHERE R.idUsuario = 1 AND R.idCancion = 1
GO

-- Funciones y Consultas para Reportes
-- Función para obtener el Top N de canciones de un artista
CREATE FUNCTION Reportes.ufn_TopCancionesArtista (@idArtista INT, @top INT)
RETURNS TABLE
AS
RETURN (
    SELECT TOP (@top) c.titulo, c.numReproducciones
    FROM Catalogo.Cancion c
    INNER JOIN Catalogo.Album a ON c.idAlbum = a.idAlbum
    WHERE a.idArtista = @idArtista
    ORDER BY c.numReproducciones DESC
);
GO

-- VALIDACIÓN DE LA FUNCIÓN
-- Consultamos las 3 canciones más escuchadas del artista con ID 1
SELECT * FROM Reportes.ufn_TopCancionesArtista(1, 3);
GO

-- PRUEBA ADICIONAL
SELECT 
    TOP_C.titulo AS Cancion,
    TOP_C.numReproducciones AS total
FROM Catalogo.Artista A
CROSS APPLY Reportes.ufn_TopCancionesArtista(A.idArtista, 2) AS TOP_C
WHERE A.idArtista = 1;
GO

-- Consulta de Reporte: Ingresos totales por tipo de plan
CREATE VIEW Reportes.vw_IngresosPorPlan
AS
SELECT 
    s.tipoPlan,
    SUM(p.monto) AS TotalRecaudado,
    COUNT(DISTINCT s.idUsuario) AS CantidadUsuarios
FROM Operacion.Suscripcion s
JOIN Operacion.Pago p ON s.idSuscripcion = p.idSuscripcion
WHERE p.resultado = 'Aprobado'
GROUP BY s.tipoPlan;
GO

-- CONSULTA DE LA VISTA
SELECT 
    tipoPlan, 
    TotalRecaudado, 
    CantidadUsuarios
FROM Reportes.vw_IngresosPorPlan;
GO

-- VALIDACIÓN DETALLADA (Opcional, para comparar con los datos base)
-- Esto te permite ver si la suma coincide con lo que hay en la tabla Pago
SELECT 
    S.tipoPlan,
    P.monto,
    P.resultado
FROM Operacion.Suscripcion S
INNER JOIN Operacion.Pago P ON S.idSuscripcion = P.idSuscripcion
WHERE P.resultado = 'Aprobado';
GO

-- Uso de Cursores
CREATE PROCEDURE Operacion.usp_FinalizarSuscripcionesVencidas
AS
BEGIN
    DECLARE @idSusc INT;
    DECLARE cur_vencimiento CURSOR FOR 
        SELECT idSuscripcion FROM Operacion.Suscripcion 
        WHERE fechaFin < CAST(GETDATE() AS DATE) AND estado = 'Activa';

    OPEN cur_vencimiento;
    FETCH NEXT FROM cur_vencimiento INTO @idSusc;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE Operacion.Suscripcion SET estado = 'Vencida' WHERE idSuscripcion = @idSusc;
        FETCH NEXT FROM cur_vencimiento INTO @idSusc;
    END

    CLOSE cur_vencimiento;
    DEALLOCATE cur_vencimiento;
END;
GO

-- Verificamos el estado ANTES de ejecutar el proceso
SELECT idSuscripcion, idUsuario, fechaFin, estado 
FROM Operacion.Suscripcion 
WHERE estado = 'Activa';
GO

select * from Operacion.Usuario

USE SoundStreamDB;
GO

select * from Operacion.Usuario
where primerNombre = 'Abel'