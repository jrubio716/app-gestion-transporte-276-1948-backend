/*
    Proyecto académico: App Gestión de Transporte - InterLogistics
    Motor: SQL Server / AWS RDS SQL Server


    Usuarios demo:
      Transportista: juan.perez@transportesandinos.com / 123456
      Coordinador:   carla.mendoza@interlogistics.com.pe / 123456
*/

if db_id(N'GestionTransporteILDB') is null
begin
    exec(N'create database GestionTransporteILDB')
end;

use GestionTransporteILDB;

set nocount on;
set xact_abort on;

/* =========================================================
   1. Eliminar stored procedures si existen
   ========================================================= */

if object_id(N'dbo.usp_notificacion_marcar_leida', N'P') is not null exec(N'drop procedure dbo.usp_notificacion_marcar_leida');
if object_id(N'dbo.usp_notificacion_listar', N'P') is not null exec(N'drop procedure dbo.usp_notificacion_listar');
if object_id(N'dbo.usp_servicio_monitorear_coordinador', N'P') is not null exec(N'drop procedure dbo.usp_servicio_monitorear_coordinador');
if object_id(N'dbo.usp_jornada_resumen_transportista', N'P') is not null exec(N'drop procedure dbo.usp_jornada_resumen_transportista');
if object_id(N'dbo.usp_evidencia_registrar', N'P') is not null exec(N'drop procedure dbo.usp_evidencia_registrar');
if object_id(N'dbo.usp_servicio_actualizar_estado', N'P') is not null exec(N'drop procedure dbo.usp_servicio_actualizar_estado');
if object_id(N'dbo.usp_servicio_obtener_detalle', N'P') is not null exec(N'drop procedure dbo.usp_servicio_obtener_detalle');
if object_id(N'dbo.usp_servicio_listar_transportista', N'P') is not null exec(N'drop procedure dbo.usp_servicio_listar_transportista');
if object_id(N'dbo.usp_usuario_obtener_perfil', N'P') is not null exec(N'drop procedure dbo.usp_usuario_obtener_perfil');
if object_id(N'dbo.usp_usuario_login', N'P') is not null exec(N'drop procedure dbo.usp_usuario_login');

/* =========================================================
   2. Eliminar tablas si existen
   ========================================================= */

if object_id(N'dbo.notificacion', N'U') is not null drop table dbo.notificacion;
if object_id(N'dbo.evidencia_entrega', N'U') is not null drop table dbo.evidencia_entrega;
if object_id(N'dbo.historial_estado_servicio', N'U') is not null drop table dbo.historial_estado_servicio;
if object_id(N'dbo.servicio_transporte', N'U') is not null drop table dbo.servicio_transporte;
if object_id(N'dbo.usuario', N'U') is not null drop table dbo.usuario;
if object_id(N'dbo.estado_servicio', N'U') is not null drop table dbo.estado_servicio;
if object_id(N'dbo.rol', N'U') is not null drop table dbo.rol;

/* =========================================================
   3. Crear tablas
   ========================================================= */

create table dbo.rol (
    id_rol tinyint not null,
    nombre nvarchar(80) not null,
    activo bit not null constraint df_rol_activo default (1),
    constraint pk_rol primary key (id_rol),
    constraint uq_rol_nombre unique (nombre)
);

create table dbo.estado_servicio (
    id_estado tinyint not null,
    codigo varchar(40) not null,
    nombre nvarchar(80) not null,
    orden_flujo tinyint not null,
    es_final bit not null constraint df_estado_servicio_es_final default (0),
    activo bit not null constraint df_estado_servicio_activo default (1),
    constraint pk_estado_servicio primary key (id_estado),
    constraint uq_estado_servicio_codigo unique (codigo),
    constraint uq_estado_servicio_nombre unique (nombre)
);

create table dbo.usuario (
    id_usuario int identity(1,1) not null,
    id_rol tinyint not null,
    nombre_completo nvarchar(120) not null,
    dni varchar(15) null,
    empresa nvarchar(150) null,
    correo varchar(150) not null,
    telefono varchar(25) null,
    licencia varchar(30) null,
    password_hash varbinary(32) not null,
    activo bit not null constraint df_usuario_activo default (1),
    fecha_creacion datetime2(0) not null constraint df_usuario_fecha_creacion default (sysdatetime()),
    constraint pk_usuario primary key (id_usuario),
    constraint uq_usuario_correo unique (correo),
    constraint fk_usuario_rol foreign key (id_rol) references dbo.rol(id_rol)
);

create table dbo.servicio_transporte (
    id_servicio int identity(1,1) not null,
    codigo_servicio varchar(30) not null,
    almacen nvarchar(150) not null,
    direccion_almacen nvarchar(250) not null,
    cliente nvarchar(150) not null,
    direccion_cliente nvarchar(250) not null,
    tipo_vehiculo nvarchar(80) not null,
    placa varchar(15) not null,
    codigo_documento varchar(50) not null,
    fecha_hora_programada datetime2(0) not null,
    id_estado tinyint not null,
    id_transportista int not null,
    id_coordinador int null,
    activo bit not null constraint df_servicio_transporte_activo default (1),
    fecha_creacion datetime2(0) not null constraint df_servicio_transporte_fecha_creacion default (sysdatetime()),
    constraint pk_servicio_transporte primary key (id_servicio),
    constraint uq_servicio_codigo unique (codigo_servicio),
    constraint fk_servicio_estado foreign key (id_estado) references dbo.estado_servicio(id_estado),
    constraint fk_servicio_transportista foreign key (id_transportista) references dbo.usuario(id_usuario),
    constraint fk_servicio_coordinador foreign key (id_coordinador) references dbo.usuario(id_usuario)
);

create table dbo.historial_estado_servicio (
    id_historial int identity(1,1) not null,
    id_servicio int not null,
    id_estado_anterior tinyint null,
    id_estado_nuevo tinyint not null,
    id_usuario_registro int not null,
    comentario nvarchar(300) null,
    fecha_registro datetime2(0) not null constraint df_historial_estado_fecha default (sysdatetime()),
    constraint pk_historial_estado_servicio primary key (id_historial),
    constraint fk_historial_servicio foreign key (id_servicio) references dbo.servicio_transporte(id_servicio),
    constraint fk_historial_estado_anterior foreign key (id_estado_anterior) references dbo.estado_servicio(id_estado),
    constraint fk_historial_estado_nuevo foreign key (id_estado_nuevo) references dbo.estado_servicio(id_estado),
    constraint fk_historial_usuario foreign key (id_usuario_registro) references dbo.usuario(id_usuario)
);

create table dbo.evidencia_entrega (
    id_evidencia int identity(1,1) not null,
    id_servicio int not null,
    descripcion nvarchar(300) null,
    ruta_s3 nvarchar(500) not null,
    nombre_archivo nvarchar(200) null,
    content_type varchar(100) null,
    id_usuario_registro int not null,
    fecha_registro datetime2(0) not null constraint df_evidencia_fecha default (sysdatetime()),
    constraint pk_evidencia_entrega primary key (id_evidencia),
    constraint fk_evidencia_servicio foreign key (id_servicio) references dbo.servicio_transporte(id_servicio),
    constraint fk_evidencia_usuario foreign key (id_usuario_registro) references dbo.usuario(id_usuario)
);

create table dbo.notificacion (
    id_notificacion int identity(1,1) not null,
    id_usuario_destino int not null,
    id_servicio int null,
    titulo nvarchar(120) not null,
    mensaje nvarchar(500) not null,
    leido bit not null constraint df_notificacion_leido default (0),
    fecha_creacion datetime2(0) not null constraint df_notificacion_fecha default (sysdatetime()),
    fecha_lectura datetime2(0) null,
    constraint pk_notificacion primary key (id_notificacion),
    constraint fk_notificacion_usuario foreign key (id_usuario_destino) references dbo.usuario(id_usuario),
    constraint fk_notificacion_servicio foreign key (id_servicio) references dbo.servicio_transporte(id_servicio)
);

/* =========================================================
   4. Índices básicos
   ========================================================= */

create index ix_usuario_rol on dbo.usuario(id_rol);
create index ix_servicio_transportista_fecha on dbo.servicio_transporte(id_transportista, fecha_hora_programada);
create index ix_servicio_estado on dbo.servicio_transporte(id_estado);
create index ix_servicio_cliente on dbo.servicio_transporte(cliente);
create index ix_historial_servicio_fecha on dbo.historial_estado_servicio(id_servicio, fecha_registro desc);
create index ix_evidencia_servicio_fecha on dbo.evidencia_entrega(id_servicio, fecha_registro desc);
create index ix_notificacion_usuario_fecha on dbo.notificacion(id_usuario_destino, fecha_creacion desc);

/* =========================================================
   5. Datos iniciales simples
   ========================================================= */

insert into dbo.rol (id_rol, nombre)
values
    (1, N'Transportista'),
    (2, N'Coordinador de operaciones');

insert into dbo.estado_servicio (id_estado, codigo, nombre, orden_flujo, es_final)
values
    (1, 'ASSIGNED', N'Asignado', 1, 0),
    (2, 'ON_WAY_TO_WAREHOUSE', N'En camino al almacén', 2, 0),
    (3, 'MERCHANDISE_PICKED_UP', N'Mercadería retirada', 3, 0),
    (4, 'ON_ROUTE_TO_CLIENT', N'En ruta al cliente', 4, 0),
    (5, 'DELIVERING', N'Descargando / entregando', 5, 0),
    (6, 'COMPLETED', N'Entrega completada', 6, 1);

set identity_insert dbo.usuario on;

insert into dbo.usuario (
    id_usuario,
    id_rol,
    nombre_completo,
    dni,
    empresa,
    correo,
    telefono,
    licencia,
    password_hash
)
values
    (
        1,
        1,
        N'Juan Pérez',
        '45678912',
        N'Transportes Andinos S.A.C.',
        'juan.perez@transportesandinos.com',
        '987 654 321',
        'A-IIIB',
        hashbytes('SHA2_256', convert(varchar(200), '123456'))
    ),
    (
        2,
        2,
        N'Carla Mendoza',
        null,
        N'InterLogistics',
        'carla.mendoza@interlogistics.com.pe',
        '987 654 321',
        null,
        hashbytes('SHA2_256', convert(varchar(200), '123456'))
    );

set identity_insert dbo.usuario off;

set identity_insert dbo.servicio_transporte on;

insert into dbo.servicio_transporte (
    id_servicio,
    codigo_servicio,
    almacen,
    direccion_almacen,
    cliente,
    direccion_cliente,
    tipo_vehiculo,
    placa,
    codigo_documento,
    fecha_hora_programada,
    id_estado,
    id_transportista,
    id_coordinador
)
values
    (
        1,
        'SV-2026-001',
        N'Neptunia',
        N'Av. Argentina 1234, Callao',
        N'Comercial Andina S.A.C.',
        N'Av. Argentina 1234, Lima 01',
        N'Camión 3.5 ton',
        'BTA-452',
        'GU-2026-000123',
        dateadd(minute, 690, cast(cast(sysdatetime() as date) as datetime2(0))),
        1,
        1,
        2
    ),
    (
        2,
        'SV-2026-002',
        N'Unimar',
        N'Av. Contralmirante Mora 163, Callao',
        N'Importaciones del Sur S.A.C.',
        N'Jr. Los Industriales 456, Lima 03',
        N'Camión 3.5 ton',
        'BTA-452',
        'GU-2026-000567',
        dateadd(minute, 740, cast(cast(sysdatetime() as date) as datetime2(0))),
        3,
        1,
        2
    ),
    (
        3,
        'SV-2026-003',
        N'APM Terminales Depósito Temporal',
        N'Av. Néstor Gambetta, Callao',
        N'Distribuidora Norte S.A.',
        N'Av. Alfredo Mendiola 780, Los Olivos',
        N'Camión 3.5 ton',
        'BTA-452',
        'GU-2026-000890',
        dateadd(minute, 960, cast(cast(sysdatetime() as date) as datetime2(0))),
        1,
        1,
        2
    );

set identity_insert dbo.servicio_transporte off;

insert into dbo.notificacion (id_usuario_destino, id_servicio, titulo, mensaje, fecha_creacion)
values
    (1, 1, N'Nueva asignación', N'Se le ha asignado un nuevo servicio.', dateadd(minute, -90, sysdatetime())),
    (1, 3, N'Cambio de hora de retiro', N'La hora de retiro del servicio ha cambiado.', dateadd(minute, -120, sysdatetime())),
    (2, 1, N'SV-2026-001', N'El transportista actualizó el estado a Mercadería retirada.', dateadd(minute, -80, sysdatetime())),
    (2, 2, N'SV-2026-002', N'El transportista actualizó el estado a En ruta al cliente.', dateadd(minute, -50, sysdatetime()));

/* =========================================================
   6. Stored procedures para Lambdas/API Gateway
   ========================================================= */

exec(N'
create procedure dbo.usp_usuario_login
    @correo varchar(150),
    @password varchar(200)
as
begin
    set nocount on

    select
        u.id_usuario,
        u.nombre_completo,
        u.dni,
        u.empresa,
        u.correo,
        u.telefono,
        u.licencia,
        r.id_rol,
        r.nombre as rol
    from dbo.usuario u
    inner join dbo.rol r
        on r.id_rol = u.id_rol
    where u.correo = @correo
      and u.password_hash = hashbytes(''SHA2_256'', convert(varchar(200), @password))
      and u.activo = 1
      and r.activo = 1
end
');

exec(N'
create procedure dbo.usp_usuario_obtener_perfil
    @id_usuario int
as
begin
    set nocount on

    select
        u.id_usuario,
        u.nombre_completo,
        r.nombre as rol,
        u.dni,
        u.empresa,
        u.correo,
        u.telefono,
        u.licencia
    from dbo.usuario u
    inner join dbo.rol r
        on r.id_rol = u.id_rol
    where u.id_usuario = @id_usuario
      and u.activo = 1
end
');

exec(N'
create procedure dbo.usp_servicio_listar_transportista
    @id_transportista int,
    @fecha date = null
as
begin
    set nocount on

    if @fecha is null
        set @fecha = cast(sysdatetime() as date)

    select
        s.id_servicio,
        s.codigo_servicio,
        s.almacen,
        s.direccion_almacen,
        s.cliente,
        s.direccion_cliente,
        s.tipo_vehiculo,
        s.placa,
        s.codigo_documento,
        s.fecha_hora_programada,
        e.id_estado,
        e.codigo as codigo_estado,
        e.nombre as estado,
        u.nombre_completo as transportista
    from dbo.servicio_transporte s
    inner join dbo.estado_servicio e
        on e.id_estado = s.id_estado
    inner join dbo.usuario u
        on u.id_usuario = s.id_transportista
    where s.id_transportista = @id_transportista
      and cast(s.fecha_hora_programada as date) = @fecha
      and s.activo = 1
    order by s.fecha_hora_programada
end
');

exec(N'
create procedure dbo.usp_servicio_obtener_detalle
    @id_servicio int
as
begin
    set nocount on

    select
        s.id_servicio,
        s.codigo_servicio,
        s.almacen,
        s.direccion_almacen,
        s.cliente,
        s.direccion_cliente,
        s.tipo_vehiculo,
        s.placa,
        s.codigo_documento,
        s.fecha_hora_programada,
        e.id_estado,
        e.codigo as codigo_estado,
        e.nombre as estado,
        t.id_usuario as id_transportista,
        t.nombre_completo as transportista,
        t.telefono as telefono_transportista,
        t.licencia,
        c.id_usuario as id_coordinador,
        c.nombre_completo as coordinador
    from dbo.servicio_transporte s
    inner join dbo.estado_servicio e
        on e.id_estado = s.id_estado
    inner join dbo.usuario t
        on t.id_usuario = s.id_transportista
    left join dbo.usuario c
        on c.id_usuario = s.id_coordinador
    where s.id_servicio = @id_servicio
      and s.activo = 1

    select
        h.id_historial,
        ea.nombre as estado_anterior,
        en.nombre as estado_nuevo,
        u.nombre_completo as usuario_registro,
        h.comentario,
        h.fecha_registro
    from dbo.historial_estado_servicio h
    left join dbo.estado_servicio ea
        on ea.id_estado = h.id_estado_anterior
    inner join dbo.estado_servicio en
        on en.id_estado = h.id_estado_nuevo
    inner join dbo.usuario u
        on u.id_usuario = h.id_usuario_registro
    where h.id_servicio = @id_servicio
    order by h.fecha_registro desc

    select
        ev.id_evidencia,
        ev.descripcion,
        ev.ruta_s3,
        ev.nombre_archivo,
        ev.content_type,
        u.nombre_completo as usuario_registro,
        ev.fecha_registro
    from dbo.evidencia_entrega ev
    inner join dbo.usuario u
        on u.id_usuario = ev.id_usuario_registro
    where ev.id_servicio = @id_servicio
    order by ev.fecha_registro desc
end
');

exec(N'
create procedure dbo.usp_servicio_actualizar_estado
    @id_servicio int,
    @id_estado_nuevo tinyint,
    @id_usuario_registro int,
    @comentario nvarchar(300) = null
as
begin
    set nocount on

    declare @id_estado_anterior tinyint

    select @id_estado_anterior = id_estado
    from dbo.servicio_transporte
    where id_servicio = @id_servicio
      and activo = 1

    if @id_estado_anterior is null
    begin
        raiserror(''El servicio no existe o está inactivo'', 16, 1)
        return
    end

    update dbo.servicio_transporte
    set id_estado = @id_estado_nuevo
    where id_servicio = @id_servicio

    insert into dbo.historial_estado_servicio (
        id_servicio,
        id_estado_anterior,
        id_estado_nuevo,
        id_usuario_registro,
        comentario
    )
    values (
        @id_servicio,
        @id_estado_anterior,
        @id_estado_nuevo,
        @id_usuario_registro,
        @comentario
    )

    select
        s.id_servicio,
        s.codigo_servicio,
        e.nombre as estado_actual,
        s.fecha_hora_programada
    from dbo.servicio_transporte s
    inner join dbo.estado_servicio e
        on e.id_estado = s.id_estado
    where s.id_servicio = @id_servicio
end
');

exec(N'
create procedure dbo.usp_evidencia_registrar
    @id_servicio int,
    @descripcion nvarchar(300),
    @ruta_s3 nvarchar(500),
    @nombre_archivo nvarchar(200) = null,
    @content_type varchar(100) = null,
    @id_usuario_registro int
as
begin
    set nocount on

    insert into dbo.evidencia_entrega (
        id_servicio,
        descripcion,
        ruta_s3,
        nombre_archivo,
        content_type,
        id_usuario_registro
    )
    values (
        @id_servicio,
        @descripcion,
        @ruta_s3,
        @nombre_archivo,
        @content_type,
        @id_usuario_registro
    )

    select
        id_evidencia,
        id_servicio,
        descripcion,
        ruta_s3,
        nombre_archivo,
        content_type,
        fecha_registro
    from dbo.evidencia_entrega
    where id_evidencia = scope_identity()
end
');

exec(N'
create procedure dbo.usp_jornada_resumen_transportista
    @id_transportista int,
    @fecha date = null
as
begin
    set nocount on

    if @fecha is null
        set @fecha = cast(sysdatetime() as date)

    select
        count(1) as total_servicios,
        sum(case when s.id_estado = 6 then 1 else 0 end) as servicios_completados,
        sum(case when s.id_estado <> 6 then 1 else 0 end) as servicios_pendientes,
        min(s.fecha_hora_programada) as primera_programacion,
        max(s.fecha_hora_programada) as ultima_programacion
    from dbo.servicio_transporte s
    where s.id_transportista = @id_transportista
      and cast(s.fecha_hora_programada as date) = @fecha
      and s.activo = 1
end
');

exec(N'
create procedure dbo.usp_servicio_monitorear_coordinador
    @id_estado tinyint = null,
    @cliente nvarchar(150) = null,
    @id_transportista int = null,
    @fecha date = null
as
begin
    set nocount on

    if @fecha is null
        set @fecha = cast(sysdatetime() as date)

    select
        s.id_servicio,
        s.codigo_servicio,
        s.almacen,
        s.cliente,
        s.direccion_cliente,
        s.tipo_vehiculo,
        s.placa,
        s.codigo_documento,
        s.fecha_hora_programada,
        e.id_estado,
        e.nombre as estado,
        t.id_usuario as id_transportista,
        t.nombre_completo as transportista
    from dbo.servicio_transporte s
    inner join dbo.estado_servicio e
        on e.id_estado = s.id_estado
    inner join dbo.usuario t
        on t.id_usuario = s.id_transportista
    where cast(s.fecha_hora_programada as date) = @fecha
      and s.activo = 1
      and (@id_estado is null or s.id_estado = @id_estado)
      and (@cliente is null or s.cliente like ''%'' + @cliente + ''%'')
      and (@id_transportista is null or s.id_transportista = @id_transportista)
    order by s.fecha_hora_programada
end
');

exec(N'
create procedure dbo.usp_notificacion_listar
    @id_usuario int,
    @solo_no_leidas bit = 0
as
begin
    set nocount on

    select
        n.id_notificacion,
        n.id_usuario_destino,
        n.id_servicio,
        s.codigo_servicio,
        n.titulo,
        n.mensaje,
        n.leido,
        n.fecha_creacion,
        n.fecha_lectura
    from dbo.notificacion n
    left join dbo.servicio_transporte s
        on s.id_servicio = n.id_servicio
    where n.id_usuario_destino = @id_usuario
      and (@solo_no_leidas = 0 or n.leido = 0)
    order by n.fecha_creacion desc
end
');

exec(N'
create procedure dbo.usp_notificacion_marcar_leida
    @id_notificacion int,
    @id_usuario int
as
begin
    set nocount on

    update dbo.notificacion
    set leido = 1,
        fecha_lectura = sysdatetime()
    where id_notificacion = @id_notificacion
      and id_usuario_destino = @id_usuario

    select
        id_notificacion,
        id_usuario_destino,
        leido,
        fecha_lectura
    from dbo.notificacion
    where id_notificacion = @id_notificacion
      and id_usuario_destino = @id_usuario
end
');

/* =========================================================
   7. Consultas de prueba rápidas
   ========================================================= */

select 'BD creada correctamente' as resultado;
select * from dbo.usuario;
select * from dbo.servicio_transporte;
select * from dbo.notificacion;


