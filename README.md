# Ari Admin Panel v4.2.4

Panel de administración para servidores FiveM (ESX) con menú cyberpunk NUI propio (sin apariencia ox_lib).

![Version](https://img.shields.io/badge/version-4.2.4-purple)
![Framework](https://img.shields.io/badge/framework-ESX-orange)

## Características

### Interfaz NUI propia (v4.2.4)
- Panel con sidebar + grid de cards (diseño distinto a ox_lib)
- Breadcrumbs de navegación clicables
- Formularios, confirmaciones y toasts cyberpunk
- Búsqueda en menús con muchas opciones
- `lib.registerContext` / `showContext` / `inputDialog` / `alertDialog` / `notify` interceptados por NUI
- Fallback opcional a ox_lib: `Config.UI.UseOxLibFallback = true`

### Gestión de Jugadores
- Lista de jugadores con búsqueda por nombre/ID
- Goto, Bring, Return (posición anterior)
- Espectear, Revivir, Congelar
- Advertencias (warns, 3 = auto-kick)
- Wipe de inventario
- Dar items, dinero (efectivo/banco), armas
- Cambiar trabajo
- Kick y Ban (temporal y permanente)

### Sistema de Baneos
- Multi-identificador: License, Steam, IP, Discord, HWID
- Ban desde menú, comando y offline
- Lista de baneados con desbaneo desde el menú
- Cola de conexión cuando el servidor está lleno
- IP Bans (panel de desarrollador)

### Vehículos
- Spawn por nombre o buscando en lista completa
- Reparar, max tune, voltear, eliminar
- Limpiar vehículos en radio de 50m
- Comandos: `/givecar`, `/delcar`, `/carlist`

### Entorno
- 14 tipos de clima con selector
- Control de hora precisa
- Congelar clima y tiempo
- Apagón (blackout)
- Clima dinámico automático

### Teleportes
- Ir al marcador del mapa
- Ir a coordenadas exactas
- TPs rápidos configurables en `config/settings.lua`

### v4.2.4 — Menú único NUI
- Sidebar + grid de cards en lugar de lista vertical tipo ox_lib
- Modales propios para input y confirmación
- Toasts cyberpunk (sustituyen `lib.notify`)
- Sin registro visual en ox_lib cuando `UseOxLibFallback = false`
- Navegación sin parpadeo al abrir submenús
- ESC cierra modal antes que el panel

### v4.1.2 — Fixes + Cyberpunk UI
- Anuncios integrados con `ari_okokChat` (`exports:ServerAnnouncement`)
- Overlay NUI cyberpunk para anuncios (animaciones, barra de tiempo)
- Pulso HUD al abrir panel admin
- Warns con overlay cyberpunk NUI
- Fix lógica de ban temporal/permanente (precedencia de permisos)
- Fix menú servidor filtrado por permisos (mods sin anuncio/clima)
- Validación admin en `getPlayers` y `getPlayerWarns`
- Checks `xPlayer` nil en eventos críticos
- `DrawText3D` fallback en bootstrap (duty tag)

### v4.0.0 — Novedades
- Menú principal filtrado por permisos (`Config.Perms`)
- Locales ES/EN (`locales/`, `Config.Locale`)
- Lista de vehículos en `data/vehicles.json` (514 modelos)
- Registro de acciones admin (`admin_audit_log`)
- Notas de staff por jugador (`admin_notes`)
- Modo servicio (duty) con tag 3D `[STAFF]`
- Gestión offline (búsqueda + ban)
- Dashboard ampliado (reportes, baneos, staff en servicio)
- Eliminar vehículos de `owned_vehicles` desde el menú
- Reportes: ver evidencia, marcar "en curso"
- Doble confirmación en acciones destructivas
- Jobs cargados sin N+1 queries

### Herramientas Admin
- Noclip (cámara libre con WASD)
- Godmode toggle
- Vanish (invisibilidad)
- ESP (nombres 3D sobre jugadores)
- Copiar coordenadas (vector3/vector4)
- HUD de coordenadas

### Sistema de Reportes
- Reportes con tipo y mensaje
- Captura de pantalla como evidencia
- Gestión de reportes para admins
- Cooldown de 30s entre reportes
- Logs a Discord

### Logs a Discord
- Integración con `ari_logs` o webhooks directos
- Embeds detallados para todas las acciones
- Screenshots en reportes

## Instalación

1. Coloca en `resources/[ari]/ari_admin`
2. Ejecuta `ari_admin.sql` en tu BD
3. Configura `config.lua` (permisos/clima) y `config/settings.lua` (webhooks, duty, TPs)
4. Añade a `server.cfg`:
```cfg
ensure ari_admin
```

## Dependencias

| Recurso | Requerido |
|---------|-----------|
| es_extended (ESX) | ✅ |
| ox_lib | ✅ |
| oxmysql | ✅ |
| screenshot-basic | ✅ (para reportes) |
| ari_logs | ❌ Opcional |
| ari_okokChat | ❌ Recomendado (anuncios) |

## Comandos

| Comando | Descripción | Tecla |
|---------|-------------|-------|
| `/admin` | Abrir panel | `F12` |
| `/report` | Enviar reporte | - |
| `/ban [id] [tiempo] [razon]` | Banear | - |
| `/unban [id]` | Desbanear | - |
| `/banoffline [id] [t] [r]` | Ban offline | - |
| `/banlist` | Lista de baneos | - |
| `/givecar [id] [modelo]` | Dar vehículo | - |
| `/delcar [id] [placa]` | Borrar vehículo | - |
| `/carlist [id]` | Ver vehículos | - |
| `/weather [tipo]` | Cambiar clima | - |
| `/time [h] [m]` | Cambiar hora | - |
| `/freezetime` | Congelar tiempo | - |
| `/freezeweather` | Congelar clima | - |
| `/blackout` | Apagón | - |

## Estructura

```
ari_admin/
├── client/
│   ├── ui.lua            # Anuncios, warns, panel pulse
│   ├── nui_dialog.lua    # inputDialog, alertDialog, notify
│   ├── nui_menu.lua      # Menú NUI (hook ox_lib context)
│   ├── bootstrap.lua     # Vehículos JSON, permisos, duty tag
│   ├── main.lua          # Menús, herramientas
│   ├── players.lua       # Lista/perfil de jugadores
│   ├── menus_extra.lua   # Audit, offline, notes, TPs
│   ├── client.lua        # Reportes, /admin
│   └── ari_admin_sync.lua
│   ui/                   # index.html, style.css, script.js
├── server/
│   ├── bootstrap.lua     # Jobs, dashboard, offline search
│   ├── audit.lua         # Registro de acciones
│   ├── notes.lua         # Notas de staff
│   ├── duty.lua          # Modo servicio
│   ├── main.lua          # Baneos, callbacks, comandos
│   ├── server.lua        # Reportes, IP bans, logs
│   └── ari_admin_sync.lua
├── shared/               # permissions.lua, locale.lua
├── locales/              # es.lua, en.lua
├── data/vehicles.json    # Catálogo de vehículos
├── config/settings.lua   # Webhooks, duty, audit, TPs
├── config.lua            # Permisos y clima
├── fxmanifest.lua
└── ari_admin.sql
```

## Créditos

- **Autora:** Ari
- **Framework:** ESX
- **UI:** NUI cyberpunk propio (ox_lib solo como dependencia técnica)
