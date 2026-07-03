/* =============================================================
   SoundStream - Objetos programables (Stored Procedures) - Fase 4
   -------------------------------------------------------------
   Por seguridad, TODAS las operaciones de escritura de la app
   (INSERT / UPDATE / DELETE) se hacen invocando estos
   procedimientos almacenados en lugar de SQL incrustado.
   Los procedimientos reciben parametros (evitan inyeccion SQL) y
   centralizan la logica de escritura en la base de datos.

   Aplicar sobre SoundStreamDB (despues de cambios_bd.sql):
       sqlcmd -S "localhost\SQLEXPRESS" -E -C -d SoundStreamDB -i objetos_programables.sql
   ============================================================= */

USE SoundStreamDB;
GO

/* =============================================================
   ESQUEMA Catalogo
   ============================================================= */

-- ---------- Artista ----------
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Artista_Insert]
    @nombre         NVARCHAR(120),
    @biografia      NVARCHAR(MAX),
    @foto           NVARCHAR(500),
    @idDiscografica INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Catalogo.Artista (nombreArtistico, biografia, foto, idDiscografica)
    VALUES (@nombre, @biografia, @foto, @idDiscografica);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Artista_Update]
    @id             INT,
    @nombre         NVARCHAR(120),
    @biografia      NVARCHAR(MAX),
    @foto           NVARCHAR(500),
    @idDiscografica INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Artista
       SET nombreArtistico = @nombre,
           biografia        = @biografia,
           foto             = @foto,
           idDiscografica   = @idDiscografica
     WHERE idArtista = @id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Artista_Delete]
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Catalogo.Artista WHERE idArtista = @id;
END
GO

-- Actualiza la URL de la foto (la baja el comando fotos_artistas desde Deezer).
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Artista_ActualizarFoto]
    @id   INT,
    @foto NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Artista SET foto = @foto WHERE idArtista = @id;
END
GO

-- ---------- Album ----------
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Album_Insert]
    @titulo           NVARCHAR(160),
    @fechaLanzamiento DATE,
    @portada          NVARCHAR(500),
    @idArtista        INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Catalogo.Album (titulo, fechaLanzamiento, portada, idArtista)
    VALUES (@titulo, @fechaLanzamiento, @portada, @idArtista);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Album_Update]
    @id               INT,
    @titulo           NVARCHAR(160),
    @fechaLanzamiento DATE,
    @portada          NVARCHAR(500),
    @idArtista        INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Album
       SET titulo           = @titulo,
           fechaLanzamiento = @fechaLanzamiento,
           portada          = @portada,
           idArtista        = @idArtista
     WHERE idAlbum = @id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Album_Delete]
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Catalogo.Album WHERE idAlbum = @id;
END
GO

-- Actualiza la URL de la portada (la baja el comando portadas_albumes).
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Album_ActualizarPortada]
    @id      INT,
    @portada NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Album SET portada = @portada WHERE idAlbum = @id;
END
GO

-- ---------- Cancion ----------
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Cancion_Insert]
    @titulo            NVARCHAR(160),
    @duracion          TIME,
    @calidadAudio      NVARCHAR(20),
    @numReproducciones INT,
    @preview           NVARCHAR(500),
    @idAlbum           INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Catalogo.Cancion (titulo, duracion, calidadAudio, numReproducciones, preview, idAlbum)
    VALUES (@titulo, @duracion, @calidadAudio, ISNULL(@numReproducciones, 0), @preview, @idAlbum);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Cancion_Update]
    @id           INT,
    @titulo       NVARCHAR(160),
    @duracion     TIME,
    @calidadAudio NVARCHAR(20),
    @idAlbum      INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Cancion
       SET titulo       = @titulo,
           duracion     = @duracion,
           calidadAudio = @calidadAudio,
           idAlbum      = @idAlbum
     WHERE idCancion = @id;
END
GO

CREATE OR ALTER PROCEDURE [Catalogo].[usp_Cancion_Delete]
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Catalogo.Cancion WHERE idCancion = @id;
END
GO

-- Suma 1 a numReproducciones cuando un usuario reproduce la cancion.
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Cancion_IncrementarReproducciones]
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Cancion
       SET numReproducciones = ISNULL(numReproducciones, 0) + 1
     WHERE idCancion = @id;
END
GO

-- Refresca la preview (URL de Deezer) y, si llega, la duracion real.
CREATE OR ALTER PROCEDURE [Catalogo].[usp_Cancion_ActualizarPreview]
    @id       INT,
    @preview  NVARCHAR(500),
    @duracion TIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Catalogo.Cancion
       SET preview  = @preview,
           duracion = COALESCE(@duracion, duracion)
     WHERE idCancion = @id;
END
GO


/* =============================================================
   ESQUEMA Operacion
   ============================================================= */

-- ---------- Usuario ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_Usuario_Insert]
    @primerNombre   NVARCHAR(50),
    @primerApellido NVARCHAR(50),
    @email          NVARCHAR(120),
    @password       NVARCHAR(255),
    @pais           NVARCHAR(50),
    @fechaRegistro  DATE,
    @estadoCuenta   NVARCHAR(20),
    @rol            NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Usuario
        (primerNombre, primerApellido, email, password, pais, fechaRegistro, estadoCuenta, rol)
    VALUES
        (@primerNombre, @primerApellido, @email, @password, @pais, @fechaRegistro, @estadoCuenta, @rol);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- ---------- Suscripcion ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_Suscripcion_Insert]
    @tipoPlan    NVARCHAR(30),
    @fechaInicio DATE,
    @fechaFin    DATE,
    @estado      NVARCHAR(20),
    @idUsuario   INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Suscripcion (tipoPlan, fechaInicio, fechaFin, estado, idUsuario)
    VALUES (@tipoPlan, @fechaInicio, @fechaFin, @estado, @idUsuario);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- Vence la suscripcion activa anterior (un solo plan activo a la vez).
CREATE OR ALTER PROCEDURE [Operacion].[usp_Suscripcion_VencerActivas]
    @idUsuario INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Operacion.Suscripcion
       SET estado = 'Vencida'
     WHERE idUsuario = @idUsuario AND estado = 'Activa';
END
GO

-- ---------- Pago ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_Pago_Insert]
    @monto         DECIMAL(10,2),
    @fechaPago     DATETIME,
    @metodoPago    NVARCHAR(40),
    @resultado     NVARCHAR(20),
    @idSuscripcion INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Pago (monto, fechaPago, metodoPago, resultado, idSuscripcion)
    VALUES (@monto, @fechaPago, @metodoPago, @resultado, @idSuscripcion);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- ---------- Reproduccion ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_Reproduccion_Insert]
    @fecha           DATETIME,
    @tiempoEscuchado TIME,
    @paisOrigen      NVARCHAR(50),
    @idUsuario       INT,
    @idCancion       INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Reproduccion (fecha, tiempoEscuchado, paisOrigen, idUsuario, idCancion)
    VALUES (@fecha, @tiempoEscuchado, @paisOrigen, @idUsuario, @idCancion);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- ---------- Playlist ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_Playlist_Insert]
    @nombre          NVARCHAR(120),
    @descripcion     NVARCHAR(255),
    @tipoVisibilidad NVARCHAR(20),
    @idUsuario       INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Operacion.Playlist (nombre, descripcion, tipoVisibilidad, idUsuario)
    VALUES (@nombre, @descripcion, @tipoVisibilidad, @idUsuario);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

CREATE OR ALTER PROCEDURE [Operacion].[usp_Playlist_Update]
    @id              INT,
    @nombre          NVARCHAR(120),
    @descripcion     NVARCHAR(255),
    @tipoVisibilidad NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Operacion.Playlist
       SET nombre          = @nombre,
           descripcion     = @descripcion,
           tipoVisibilidad = @tipoVisibilidad
     WHERE idPlaylist = @id;
END
GO

-- Borra la playlist y, antes, sus filas en la tabla puente (no hay cascade).
CREATE OR ALTER PROCEDURE [Operacion].[usp_Playlist_Delete]
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Operacion.Cancion_Playlist WHERE idPlaylist = @id;
    DELETE FROM Operacion.Playlist          WHERE idPlaylist = @id;
END
GO

-- ---------- Cancion_Playlist (tabla puente) ----------
CREATE OR ALTER PROCEDURE [Operacion].[usp_CancionPlaylist_Insert]
    @idCancion  INT,
    @idPlaylist INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Operacion.Cancion_Playlist
                    WHERE idCancion = @idCancion AND idPlaylist = @idPlaylist)
        INSERT INTO Operacion.Cancion_Playlist (idCancion, idPlaylist)
        VALUES (@idCancion, @idPlaylist);
END
GO

CREATE OR ALTER PROCEDURE [Operacion].[usp_CancionPlaylist_Delete]
    @idCancion  INT,
    @idPlaylist INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Operacion.Cancion_Playlist
     WHERE idCancion = @idCancion AND idPlaylist = @idPlaylist;
END
GO

