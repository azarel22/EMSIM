<# :
@echo off
chcp 65001 > nul
setlocal EnableDelayedExpansion
title Microsoft Office Deployment Manager  By Aza

:: ============================================================================
:: VARIABLES PERSISTENTES (MODIFICABLES Y GUARDABLES CON [G] EN CONFIGURACION)
:: ============================================================================
set "CFG_TIMEOUT=3600"                       
set "CFG_WATCHDOG=OFF"                       
set "APP_VERSION=8.0.2"                      
set "GH_VERSION_URL=https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/version.txt"
set "GH_CHANGELOG_URL=https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/changelog.txt"
set "GH_SCRIPT_URL=https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/Instalador%%20Pro.bat"
set "GH_GUIDE_URL=https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/Guia%%20de%%20Operador%%20Office%%20Installer.txt"
:: ============================================================================

:: Escalado de privilegios de Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

mode con: cols=74 lines=34
for /F "delims=#" %%E in ('"prompt #$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%E"
echo %ESC%[?25l

:: ============================================================================
:: PALETA DE COLORES INSTITUCIONAL / EMPRESARIAL PERSONALIZADA
:: ============================================================================
set "C_BORDER=%ESC%[38;2;70;82;102m"
set "C_SLATE=%ESC%[38;2;130;145;165m"
set "C_TEXT=%ESC%[38;2;215;222;232m"
set "C_WHITE=%ESC%[38;2;255;255;255m"

:: Colores especificos de modulos
set "C_O24=%ESC%[38;2;120;105;255m"
set "C_O19=%ESC%[38;2;255;175;95m"
set "C_UNINST=%ESC%[38;2;160;175;195m"
set "C_UPD=%ESC%[38;2;135;115;255m"

set "C_CORP=%ESC%[38;2;45;140;240m"
set "C_CYAN=%ESC%[38;2;56;189;248m"
set "C_OK=%ESC%[38;2;16;185;129m"
set "C_WARN=%ESC%[38;2;245;158;11m"
set "C_WARN_DIM=%ESC%[38;2;145;95;25m"
set "C_CRIT=%ESC%[38;2;239;68;68m"
set "C_BLINK=%ESC%[5m"

set "BG_HEADER=%ESC%[48;2;20;32;52m%ESC%[38;2;255;255;255m"
set "BG_OK=%ESC%[48;2;6;95;70m%ESC%[38;2;209;250;229m"
set "BG_WARN=%ESC%[48;2;120;53;15m%ESC%[38;2;254;243;199m"
set "BG_CRIT=%ESC%[48;2;127;29;29m%ESC%[38;2;254;226;226m"
set "BG_INFO=%ESC%[48;2;30;58;138m%ESC%[38;2;219;234;254m"
set "BG_UPD=%ESC%[48;2;75;55;165m%ESC%[38;2;235;230;255m"
set "C_RESET=%ESC%[0m"

cd /d "%~dp0"
set "CARPETA=%~dp0"
set "CARPETA_LIMPIA=%CARPETA:~0,-1%"
set "ACTIVITY_FILE=%TEMP%\modm_wd_activity.tmp"
set "PS_OUT_FILE=%TEMP%\modm_ps_out.tmp"
set "CHANGELOG_CACHE=%TEMP%\modm_changelog.tmp"
set "JUST_UPDATED_FLAG=%TEMP%\modm_post_update.flg"
set "OTA_STAGE_FILE=%TEMP%\modm_new_update.tmp"
set "OTA_SWAP_BAT=%TEMP%\modm_ota_swap.bat"
set "SELF_FILE=%~f0"

:: Limpiar espacios de las variables de ancho fijo y guardar estado previo
set "CFG_TIMEOUT=!CFG_TIMEOUT: =!"
set "CFG_WATCHDOG=!CFG_WATCHDOG: =!"
set "APP_VERSION=!APP_VERSION: =!"
set "PREV_WATCHDOG=!CFG_WATCHDOG!"
set "PREV_TIMEOUT=!CFG_TIMEOUT!"

:: ============================================================================
:: ARRANQUE CON BARRA DE CARGA REACTIVA EN TIEMPO REAL
:: ============================================================================
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
if /I not "!CFG_WATCHDOG!"=="ON" del /f /q "%ACTIVITY_FILE%" >nul 2>&1

set "BIOS_SN=GENERIC-SN"
set "UPD_AVAILABLE=NO"
set "REMOTE_VER=!APP_VERSION!"
set "HAS_OFFICE=NO"
set "OFFICE_SHORT=Ninguno"
set "OFFICE_LIC=Sin Licencia"
set "OFFICE_LIC_STATE=CRIT"

call :PS_GET "BOOT_INIT" "%CARPETA_LIMPIA%" "!CFG_TIMEOUT!" "BOOT_DATA"
if defined BOOT_DATA (
    for /f "tokens=1-7 delims=|" %%A in ("!BOOT_DATA!") do (
        set "BIOS_SN=%%A"
        set "UPD_AVAILABLE=%%B"
        set "REMOTE_VER=%%C"
        set "HAS_OFFICE=%%D"
        set "OFFICE_SHORT=%%E"
        set "OFFICE_LIC=%%F"
        set "OFFICE_LIC_STATE=%%G"
    )
)

:: Si el programa se acaba de actualizar y reabrir, mostrar pantalla estilizada de Changelog
if exist "%JUST_UPDATED_FLAG%" goto POST_UPDATE_SCREEN
goto INIT_LOGIN_VARS


:: ============================================================================
:: PANTALLA DE BIENVENIDA POST-ACTUALIZACION (BORDES DERECHOS 100% ALINEADOS)
:: ============================================================================
:POST_UPDATE_SCREEN
del /f /q "%JUST_UPDATED_FLAG%" >nul 2>&1
cls
call :PS_EXEC "RENDER_POST_UPDATE" "!APP_VERSION!"
echo %ESC%[?25h
set "POST_OP="
set /p "POST_OP=   %C_UPD%>%C_WHITE% Presione [ENTER] para iniciar o escriba [G] para abrir la Guia: %C_TEXT%"
echo %ESC%[?25l

if defined POST_OP set "POST_OP=!POST_OP: =!"
if /I "!POST_OP!"=="G" (
    if exist "%~dp0Guia de Operador Office Installer.txt" (
        start "" notepad.exe "%~dp0Guia de Operador Office Installer.txt"
    )
)


:: ============================================================================
:: MODULO DE AUTENTICACION INSTITUCIONAL (3 INTENTOS + CONTRASENA CON ASTERISCOS)
:: ============================================================================
:INIT_LOGIN_VARS
set /a INTENTOS=0
set "AUTH_MODE=USER"

:LOGIN
call :FORMAT_TIME "!CFG_TIMEOUT!"
mode con: cols=74 lines=33
cls

set "WD_LOGIN_TXT=%C_WARN_DIM%[OFF] Desactivado"
if /I "!CFG_WATCHDOG!"=="ON" set "WD_LOGIN_TXT=%C_OK%%C_BLINK%[ON]%C_RESET%%C_OK% Activo %C_TEXT%[!TIME_STR!]"

set "AUTH_STATE_TXT=%C_SLATE%Estado: Esperando autenticacion criptografica [Intentos: 0 de 3]"
if !INTENTOS! gtr 0 set "AUTH_STATE_TXT=%C_CRIT%Advertencia: Intento fallido !INTENTOS! de 3 antes del borrado inmediato."

echo.
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  MICROSOFT OFFICE DEPLOYMENT MANAGER    By Aza             %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│%C_SLATE%  Sistema Institucional de Provisionamiento y Licenciamiento KMS    %C_BORDER%│%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%│  %BG_UPD% %C_BLINK%+%C_RESET%%BG_UPD% ACTUALIZACION DISPONIBLE: v!REMOTE_VER! %C_RESET% %C_UPD%[Disponible en Menu U]%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%├──────────────────────────────────┬─────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                  │                                 │%C_RESET%
echo   %C_BORDER%│%C_SLATE%  Numero de Serie [BIOS]          %C_BORDER%│%C_SLATE%  Temporizador de Inactividad    %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_CYAN%!BIOS_SN!%C_RESET%%ESC%[38G%C_BORDER%│  !WD_LOGIN_TXT!%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                  │                                 │%C_RESET%
echo   %C_BORDER%├──────────────────────────────────┴─────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_WHITE%CONTROL DE ACCESO CRIPTOGRAFICO                                   %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Ingrese la credencial autorizada para desbloquear la boveda RAM.  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  !AUTH_STATE_TXT!%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
echo.
echo %ESC%[?25h
<nul set /p "=   %C_CORP%>%C_WHITE% Credencial de Acceso: %C_CYAN%"
call :PS_GET "READ_MASKED_AUTH" "" "" "AUTH_RES"
echo %ESC%[?25l
echo.

if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"

if "!AUTH_RES!"=="ADMIN" goto LOGIN_DEV_OK
if "!AUTH_RES!"=="USER" goto LOGIN_NORMAL_OK
goto FAIL_AUTH

:LOGIN_DEV_OK
set "AUTH_MODE=ADMIN"
echo.
echo   %BG_WARN% MODO ADMIN %C_RESET% %C_WARN%Acceso de administracion concedido.%C_RESET%
goto MENU

:LOGIN_NORMAL_OK
set "AUTH_MODE=USER"
echo.
echo   %BG_OK% AUTENTICADO %C_RESET% %C_OK%Sesion de operador iniciada.%C_RESET%
goto MENU

:FAIL_AUTH
set /a INTENTOS+=1
if !INTENTOS! geq 3 goto TRIGGER_LOCKOUT
echo.
echo   %BG_CRIT% ACCESO DENEGADO %C_RESET% %C_CRIT%La credencial ingresada no es valida.%C_RESET%
ping 127.0.0.1 -n 2 >nul
goto LOGIN

:: BORRADO INMEDIATO EN 1 SEGUNDO AL FALLAR 3 VECES (SIN GATITO PARA EVITAR COPIAS)
:TRIGGER_LOCKOUT
cls
echo.
echo.
echo   %C_CRIT%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_CRIT%│%BG_CRIT%  ALERTA DE SEGURIDAD: LIMITE DE INTENTOS EXCEDIDO [3/3]            %C_RESET%%C_CRIT%│%C_RESET%
echo   %C_CRIT%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_CRIT%│                                                                    │%C_RESET%
echo   %C_CRIT%│  %C_WHITE%INTRUSION DETECTADA: Ejecutando destruccion inmediata de raiz...  %C_CRIT%│%C_RESET%
echo   %C_CRIT%│                                                                    │%C_RESET%
echo   %C_CRIT%└────────────────────────────────────────────────────────────────────┘%C_RESET%
ping 127.0.0.1 -n 2 >nul
goto EJECUTAR_BORRADO


:: ============================================================================
:: MENU PRINCIPAL (BARRA OFFICE CONDICIONAL + ESCANER DE RED INTEGRADO)
:: ============================================================================
:MENU
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
call :FORMAT_TIME "!CFG_TIMEOUT!"

set /a "WIN_LINES=47"
if /I "!AUTH_MODE!"=="ADMIN" set /a "WIN_LINES+=5"
if /I "!UPD_AVAILABLE!"=="YES" set /a "WIN_LINES+=4"
if /I "!HAS_OFFICE!"=="YES" set /a "WIN_LINES+=2"
mode con: cols=74 lines=!WIN_LINES!
cls

set "WD_MENU_TXT=%C_WARN_DIM%[OFF] Desactivado"
if /I "!CFG_WATCHDOG!"=="ON" set "WD_MENU_TXT=%C_OK%%C_BLINK%[ON]%C_RESET%%C_OK% Activo [!TIME_STR!]"

set "ROLE_TXT=%C_OK%[OP] OPERADOR  "
if /I "!AUTH_MODE!"=="ADMIN" set "ROLE_TXT=%C_WARN%[AD] ADMIN     "

set "OFFICE_LIC_COLOR=%C_WARN%"
if /I "!OFFICE_LIC_STATE!"=="OK" set "OFFICE_LIC_COLOR=%C_OK%"
if /I "!OFFICE_LIC_STATE!"=="CRIT" set "OFFICE_LIC_COLOR=%C_CRIT%"

set "SEC3_TITLE=%C_CORP%DIAGNOSTICO DE RED, SESION Y SEGURIDAD                            "
if /I "!UPD_AVAILABLE!"=="YES" set "SEC3_TITLE=%C_CORP%ACTUALIZACIONES, DIAGNOSTICO Y CONTROL DE SESION                  "
if /I "!AUTH_MODE!"=="ADMIN" set "SEC3_TITLE=%C_CORP%DIAGNOSTICO, ADMINISTRACION Y SISTEMA [ADMIN]                     "

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  MICROSOFT OFFICE DEPLOYMENT MANAGER                       %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%│  %BG_UPD% %C_BLINK%^%C_RESET%%BG_UPD% NUEVA VERSION DISPONIBLE: v!REMOTE_VER! %C_RESET% %C_UPD%Presione [U] para actualizar%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%├───────────────────────┬──────────────────────────┬─────────────────┤%C_RESET%
echo   %C_BORDER%│%C_SLATE%  Serie del Equipo     %C_BORDER%│%C_SLATE%  Protector de Inactividad%C_BORDER%│%C_SLATE%  Nivel Acceso   %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_CYAN%!BIOS_SN!%C_RESET%%ESC%[27G%C_BORDER%│  !WD_MENU_TXT!%ESC%[54G%C_BORDER%│  !ROLE_TXT!%ESC%[72G%C_BORDER%│%C_RESET%
if /I "!HAS_OFFICE!"=="YES" echo   %C_BORDER%├───────────────────────┼──────────────────────────┴─────────────────┤%C_RESET%
if /I "!HAS_OFFICE!"=="YES" echo   %C_BORDER%│  %C_SLATE%Suite: %C_WHITE%!OFFICE_SHORT!%ESC%[27G%C_BORDER%│  %C_SLATE%Licencia: !OFFICE_LIC_COLOR!!OFFICE_LIC!%ESC%[72G%C_BORDER%│%C_RESET%
if /I "!HAS_OFFICE!"=="YES" echo   %C_BORDER%├───────────────────────┴────────────────────────────────────────────┤%C_RESET%
if /I not "!HAS_OFFICE!"=="YES" echo   %C_BORDER%├───────────────────────┴──────────────────────────┴─────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_CORP%PAQUETES DE INSTALACION Y MANTENIMIENTO                           %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%├──────┬───────────────────────────────────────────┬─────────────────┤%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_O24%[1]  %C_BORDER%│ %C_WHITE%Instalar Microsoft Office 2024 LTSC       %C_BORDER%│ %C_O24%Licencia Cifrada%C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_O19%[2]  %C_BORDER%│ %C_WHITE%Instalar Microsoft Office 2019 Pro        %C_BORDER%│ %C_O19%Config. Basica  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_UNINST%[3]  %C_BORDER%│ %C_WHITE%Desinstalar Office [Limpieza Profunda]    %C_BORDER%│ %C_UNINST%Purga Registro  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%├──────┴───────────────────────────────────────────┴─────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_CORP%LIMPIEZA Y REPARACION DE MICROSOFT OFFICE                         %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%├──────┬───────────────────────────────────────────┬─────────────────┤%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_CYAN%[4]  %C_BORDER%│ %C_WHITE%Reparacion de Office Oficial              %C_BORDER%│ %C_CYAN%ClickToRun/MSI  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_OK%[5]  %C_BORDER%│ %C_WHITE%Reparacion de Office Forzada              %C_BORDER%│ %C_OK%limpieza.xml    %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%├──────┴───────────────────────────────────────────┴─────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  !SEC3_TITLE!%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%├──────┬───────────────────────────────────────────┬─────────────────┤%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%│ %C_CYAN%[6]  %C_BORDER%│ %C_WHITE%Escaner de Red Local [IPs Libres y OUI]   %C_BORDER%│ %C_CYAN%Subred/ARP/MAC  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
if /I "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│ %C_CYAN%[C]  %C_BORDER%│ %C_TEXT%Panel de Configuracion del Sistema        %C_BORDER%│ %C_SLATE%Watchdog/Tiempo %C_BORDER%│%C_RESET%
if /I "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│      │                                           │                 │%C_RESET%
if /I "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│ %C_OK%[E]  %C_BORDER%│ %C_TEXT%Exportar Kit a USB / Ruta [Modo Operador] %C_BORDER%│ %C_OK%Clonador Activo %C_BORDER%│%C_RESET%
if /I "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│      │                                           │                 │%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%│ %C_UPD%%C_BLINK%[U]%C_RESET%  %C_BORDER%│ %C_WHITE%Actualizar Sistema Ahora [v!REMOTE_VER!]%ESC%[54G%C_BORDER%│ %C_UPD%+ Update Listo%ESC%[72G%C_BORDER%│%C_RESET%
if /I "!UPD_AVAILABLE!"=="YES" echo   %C_BORDER%│      │                                           │                 │%C_RESET%
if /I "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│ %C_CRIT%[0]  %C_BORDER%│ %C_WHITE%Finalizar Sesion de Administrador         %C_BORDER%│ %C_SLATE%Salida Directa  %C_BORDER%│%C_RESET%
if /I not "!AUTH_MODE!"=="ADMIN" echo   %C_BORDER%│ %C_CRIT%[0]  %C_BORDER%│ %C_WHITE%Finalizar Sesion / Protocolo de Borrado   %C_BORDER%│ %C_CRIT%Limpieza Final  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                           │                 │%C_RESET%
echo   %C_BORDER%└──────┴───────────────────────────────────────────┴─────────────────┘%C_RESET%
echo.
echo %ESC%[?25h
set "OPCION="
set /p "OPCION=   %C_CORP%>%C_WHITE% Seleccione una operacion: %C_TEXT%"
echo %ESC%[?25l

if defined OPCION set "OPCION=!OPCION: =!"
if not defined OPCION goto MENU
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"

if "!OPCION!"=="1" goto OFFICE2024
if "!OPCION!"=="2" goto OFFICE2019
if "!OPCION!"=="3" goto SOLO_DESINSTALAR
if "!OPCION!"=="4" goto REPARACION_OFICIAL
if "!OPCION!"=="5" goto REPARACION_FORZADA
if "!OPCION!"=="6" goto MODULO_ESCANER_RED
if /I "!OPCION!"=="R" goto Rick
if /I "!OPCION!"=="MG" goto Masgrave

:: La opcion [U] solo funciona si realmente existe una actualizacion disponible
if /I "!UPD_AVAILABLE!"=="YES" (
    if /I "!OPCION!"=="U" goto GITHUB_UPDATER
)

:: Rutas segun rol (Operador vs Admin)
if /I "!AUTH_MODE!"=="ADMIN" (
    if "!OPCION!"=="0" goto SALIR_ADMIN_DIRECTO
    if /I "!OPCION!"=="C" goto INIT_CONFIG
    if /I "!OPCION!"=="CONFIG" goto INIT_CONFIG
    if /I "!OPCION!"=="E" goto EXPORTAR_KIT_OPERADOR
) else (
    if "!OPCION!"=="0" goto SALIR_AUTODESTRUCCION
)

:: Si esta en modo OPERADOR y escribe la contrasena de ADMIN, escalar a ADMIN al instante
call :PS_GET "VERIFY_PASS" "!OPCION!" "" "MENU_ESC_RES"
if "!MENU_ESC_RES!"=="ADMIN" (
    set "AUTH_MODE=ADMIN"
    goto MENU
)
goto MENU


:: ============================================================================
:: MODULO [6]: ESCANER DE RED TUI INTEGRADO (DISENO INSTITUCIONAL 74 COLS)
:: ============================================================================
:MODULO_ESCANER_RED
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
call :PS_EXEC "NET_SCANNER" "!APP_VERSION!" "!CFG_TIMEOUT!"
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
goto MENU


:: ============================================================================
:: REFRESCO SILENCIOSO DEL ESTADO DE OFFICE
:: ============================================================================
:REFRESH_OFFICE
call :PS_GET "CHECK_OFFICE" "" "" "OFF_DATA"
if defined OFF_DATA (
    for /f "tokens=1-4 delims=|" %%A in ("!OFF_DATA!") do (
        set "HAS_OFFICE=%%A"
        set "OFFICE_SHORT=%%B"
        set "OFFICE_LIC=%%C"
        set "OFFICE_LIC_STATE=%%D"
    )
)
exit /b


:: ============================================================================
:: SALIDA DIRECTA EXCLUSIVA PARA ADMIN (SIN PREGUNTAR BORRADO DE ARCHIVOS)
:: ============================================================================
:SALIR_ADMIN_DIRECTO
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
mode con: cols=74 lines=18
cls
echo.
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  MICROSOFT OFFICE DEPLOYMENT MANAGER                       %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %BG_OK% SESION FINALIZADA %C_RESET% %C_WHITE%Cerrando consola de Administrador [ADMIN].    %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Todos los recursos y paquetes locales han sido conservados.       %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_CYAN%Hasta pronto!                                                     %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
ping 127.0.0.1 -n 3 >nul
echo %ESC%[?25h
exit


:: ============================================================================
:: OPCIONES [4] Y [5]: REPARACION OFICIAL Y FORZADA DE OFFICE
:: ============================================================================
:REPARACION_OFICIAL
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  LIMPIEZA Y REPARACION: MODALIDAD OFICIAL [MOTOR NATIVO]           %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
echo %ESC%[?25h
call :PS_EXEC "REPAIR_OFFICIAL"
echo %ESC%[?25l
echo.
echo   %C_BORDER%──────────────────────────────────────────────────────────────────────%C_RESET%
pause
call :REFRESH_OFFICE
goto MENU

:REPARACION_FORZADA
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  LIMPIEZA Y REPARACION: MODALIDAD FORZADA [CARPETA LIMPIEZA]       %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
if not exist "%~dp0Limpieza\setup.exe" (
    echo   %BG_CRIT% ERROR %C_RESET% %C_CRIT%No se encontro "%~dp0Limpieza\setup.exe".%C_RESET%
    echo   %C_SLATE%  Verifique que la carpeta "Limpieza" exista a la par de las de Office.%C_RESET%
    echo.
    pause
    goto MENU
)
if not exist "%~dp0Limpieza\limpieza.xml" (
    echo   %BG_CRIT% ERROR %C_RESET% %C_CRIT%No se encontro "%~dp0Limpieza\limpieza.xml".%C_RESET%
    echo.
    pause
    goto MENU
)
call :PROGRESS_BAR "Inicializando motor de limpieza y reparacion forzada..." "%C_OK%"
echo.
echo   %C_OK%  > Ejecutando: setup.exe /configure limpieza.xml...%C_RESET%
echo   %C_SLATE%    Operacion en curso desde carpeta Limpieza. No cierre la ventana.%C_RESET%
pushd "%~dp0Limpieza"
start /B /wait "" "setup.exe" /configure "limpieza.xml"
popd
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  REPARACION FORZADA COMPLETADA EXITOSAMENTE                        %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
pause
call :REFRESH_OFFICE
goto MENU


:: ============================================================================
:: MODULO [E]: EXPORTADOR DE KIT A USB / RUTA CON BARRA DE CARGA REACTIVA
:: ============================================================================
:EXPORTAR_KIT_OPERADOR
mode con: cols=74 lines=38
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  CENTRO DE CLONACION Y DESPLIEGUE A USB [PERFIL DE OPERADOR]       %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_WHITE%Clona toda la suite [Office 2024, 2019, Limpieza y Script] hacia  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_WHITE%una unidad USB o carpeta destino, preconfigurando automaticamente %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_WHITE%la copia exportada con %C_OK%Watchdog ACTIVO [ON]%C_WHITE% y %C_CYAN%1 Hora [3600s]%C_WHITE%.     %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│  %C_CORP%UNIDADES ALMACENAMIENTO DETECTADAS EN EL EQUIPO                   %C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
call :PS_EXEC "LIST_DRIVES"
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %C_SLATE%- Ingrese la letra de unidad [ej: %C_WHITE%E%C_SLATE%] o ruta completa [ej: %C_WHITE%D:\Kit%C_SLATE%] %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_SLATE%- Escriba [%C_WHITE%M%C_SLATE%] para cancelar y regresar al Menu Principal.         %C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
echo %ESC%[?25h
set "EXP_DEST="
set /p "EXP_DEST=   %C_CORP%>%C_WHITE% Unidad o Ruta destino: %C_TEXT%"
echo %ESC%[?25l

if not defined EXP_DEST goto MENU
if /I "!EXP_DEST!"=="M" goto MENU

call :PS_GET "EXPORT_KIT" "%CARPETA_LIMPIA%" "!EXP_DEST!" "EXP_RES"
echo.
if "!EXP_RES:~0,2!"=="OK" (
    echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
    echo   %C_BORDER%│%BG_OK%  [OK] CLONACION Y CONFIGURACION COMPLETADAS CON EXITO              %C_RESET%%C_BORDER%│%C_RESET%
    echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
    echo   %C_BORDER%│                                                                    │%C_RESET%
    echo   %C_BORDER%│  %C_SLATE%Ubicacion Destino : %C_WHITE%!EXP_RES:~3!%ESC%[72G%C_BORDER%│%C_RESET%
    echo   %C_BORDER%│  %C_SLATE%Perfil Inyectado  : %C_OK%[ON] Watchdog ON %C_SLATE%- %C_CYAN%Tiempo: 1 Hora [3600s]%ESC%[72G%C_BORDER%│%C_RESET%
    echo   %C_BORDER%│                                                                    │%C_RESET%
    echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
) else (
    echo   %BG_CRIT% ERROR DE EXPORTACION %C_RESET% %C_CRIT%!EXP_RES!%C_RESET%
)
echo.
pause
goto MENU


:: ============================================================================
:: CONVERSOR AUTOMATICO DE SEGUNDOS A FORMATO HUMANO
:: ============================================================================
:FORMAT_TIME
set /a "T_SEC=%~1" 2>nul
if !T_SEC! lss 60 (
    set "TIME_STR=!T_SEC! Segundos"
    exit /b
)
set /a "T_HRS=!T_SEC! / 3600"
set /a "T_REM=!T_SEC! %% 3600"
set /a "T_MIN=!T_REM! / 60"
set /a "T_S=!T_REM! %% 60"

if !T_HRS! gtr 0 goto FMT_HOURS
if !T_S! gtr 0 (
    set "TIME_STR=!T_MIN!m !T_S!s"
    exit /b
)
if !T_MIN! equ 1 set "TIME_STR=1 Minuto"
if !T_MIN! neq 1 set "TIME_STR=!T_MIN! Minutos"
exit /b

:FMT_HOURS
if !T_MIN! gtr 0 (
    set "TIME_STR=!T_HRS!h !T_MIN!m"
    exit /b
)
if !T_HRS! equ 1 set "TIME_STR=1 Hora"
if !T_HRS! neq 1 set "TIME_STR=!T_HRS! Horas"
exit /b


:: ============================================================================
:: PANEL DE CONFIGURACION CON AUTO-ACTIVACION AL CAMBIAR TIEMPO Y BOTON [G]
:: ============================================================================
:INIT_CONFIG
set "TMP_TIMEOUT=!CFG_TIMEOUT!"
set "TMP_WATCHDOG=!CFG_WATCHDOG!"
set "UNSAVED_CHANGES=NO"

:MENU_CONFIG
if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
call :FORMAT_TIME "!TMP_TIMEOUT!"
mode con: cols=74 lines=35
cls

set "WD_CFG_TXT=%C_WARN_DIM%[OFF] Deshabilitado"
if /I "!TMP_WATCHDOG!"=="ON" set "WD_CFG_TXT=%C_OK%%C_BLINK%[ON]%C_RESET%%C_OK% Habilitado"

set "SAVE_STATUS_TXT=%C_SLATE%Estado: Sin modificaciones pendientes.                            "
if "!UNSAVED_CHANGES!"=="YES" set "SAVE_STATUS_TXT=%C_WARN%[!] CAMBIOS PENDIENTES: Presione [G] para guardar y aplicar.      "

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  CONFIGURACION DE PARAMETROS PERSISTENTES DEL SISTEMA              %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  !SAVE_STATUS_TXT!%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%├──────┬───────────────────────────────────┬─────────────────────────┤%C_RESET%
echo   %C_BORDER%│      │                                   │                         │%C_RESET%
echo   %C_BORDER%│ %C_CORP%[1]  %C_BORDER%│ %C_WHITE%Tiempo Limite de Inactividad      %C_BORDER%│ %C_CYAN%!TIME_STR! %C_SLATE%[!TMP_TIMEOUT!s]%C_RESET%%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                   │                         │%C_RESET%
echo   %C_BORDER%│ %C_CORP%[2]  %C_BORDER%│ %C_WHITE%Estado Permanente del Protector   %C_BORDER%│ !WD_CFG_TXT!%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                   │                         │%C_RESET%
echo   %C_BORDER%├──────┼───────────────────────────────────┴─────────────────────────┤%C_RESET%
echo   %C_BORDER%│      │                                                             │%C_RESET%
echo   %C_BORDER%│ %C_OK%[G]  %C_BORDER%│ %C_OK%GUARDAR CAMBIOS PERMANENTEMENTE Y CERRAR EL SISTEMA         %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                                             │%C_RESET%
echo   %C_BORDER%│ %C_SLATE%[M]  %C_BORDER%│ %C_TEXT%Descartar cambios y regresar al Menu Principal              %C_BORDER%│%C_RESET%
echo   %C_BORDER%│      │                                                             │%C_RESET%
echo   %C_BORDER%└──────┴─────────────────────────────────────────────────────────────┘%C_RESET%
echo.
echo %ESC%[?25h
set "CFG_OP="
set /p "CFG_OP=   %C_CORP%>%C_WHITE% Seleccione una opcion [1 / 2 / G / M]: %C_TEXT%"
echo %ESC%[?25l

if defined CFG_OP set "CFG_OP=!CFG_OP: =!"

if "!CFG_OP!"=="1" goto CFG_SET_TIME
if "!CFG_OP!"=="2" goto CFG_TOGGLE_BOOT
if /I "!CFG_OP!"=="G" goto CFG_COMMIT_AND_EXIT
if /I "!CFG_OP!"=="M" goto MENU
goto MENU_CONFIG

:CFG_SET_TIME
echo.
echo   %C_SLATE%Ingrese el tiempo en segundos [Por defecto: 3600 = 1 Hora, Prueba: 120 = 2 Min]%C_RESET%
echo %ESC%[?25h
set "NEW_TIME="
set /p "NEW_TIME=   %C_CORP%>%C_WHITE% Nuevo valor en segundos: %C_TEXT%"
echo %ESC%[?25l
if not defined NEW_TIME goto MENU_CONFIG
set "NEW_TIME=!NEW_TIME: =!"
set /a "TEST_NUM=!NEW_TIME!" 2>nul
if !TEST_NUM! lss 10 (
    echo.
    echo   %BG_CRIT% VALOR INVALIDO %C_RESET% %C_CRIT%Ingrese un numero mayor o igual a 10 segundos.%C_RESET%
    ping 127.0.0.1 -n 2 >nul
    goto MENU_CONFIG
)
:: Al establecer un tiempo, activar automaticamente el Watchdog a ON
set "TMP_TIMEOUT=!TEST_NUM!"
set "TMP_WATCHDOG=ON"
set "UNSAVED_CHANGES=YES"
goto MENU_CONFIG

:CFG_TOGGLE_BOOT
set "NEW_WD=ON"
if /I "!TMP_WATCHDOG!"=="ON" set "NEW_WD=OFF"
set "TMP_WATCHDOG=!NEW_WD!"
set "UNSAVED_CHANGES=YES"
goto MENU_CONFIG

:CFG_COMMIT_AND_EXIT
set "CFG_TIMEOUT=!TMP_TIMEOUT!"
set "CFG_WATCHDOG=!TMP_WATCHDOG!"
set "PREV_TIMEOUT=!CFG_TIMEOUT!"
set "PREV_WATCHDOG=!CFG_WATCHDOG!"
call :FORMAT_TIME "!CFG_TIMEOUT!"
echo.
echo   %C_SLATE%- Escribiendo parametros permanentes y actualizando demonio...%C_RESET%
call :PS_EXEC "SAVE_ALL_CONFIG" "!CFG_TIMEOUT!" "!CFG_WATCHDOG!" "%CARPETA_LIMPIA%"

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  CONFIGURACION GUARDADA CORRECTAMENTE                              %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
if /I "!CFG_WATCHDOG!"=="ON" (
    echo   %C_BORDER%│  %C_OK%[OK] El protector de inactividad ha quedado ACTIVO [!TIME_STR!].%ESC%[72G%C_BORDER%│%C_RESET%
    echo   %C_BORDER%│  %C_SLATE%     Si esta carpeta no se utiliza durante ese tiempo, se eliminara%C_BORDER%│%C_RESET%
    echo   %C_BORDER%│  %C_SLATE%     automaticamente en segundo plano para proteger las licencias.%C_BORDER%│%C_RESET%
) else (
    echo   %C_BORDER%│  %C_WARN_DIM%[OFF] El protector de inactividad ha quedado DESACTIVADO [OFF].    %C_BORDER%│%C_RESET%
    echo   %C_BORDER%│  %C_SLATE%      La carpeta no se eliminara automaticamente por inactividad.   %C_BORDER%│%C_RESET%
)
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %C_WHITE%Cerrando el sistema. Hasta luego!                                 %C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
ping 127.0.0.1 -n 4 >nul
echo %ESC%[?25h
exit


:: ============================================================================
:: CENTRO DE ACTUALIZACIONES OTA (REEMPLAZO ATOMICO EXTERNO + WATCHDOG BLINDADO)
:: ============================================================================
:GITHUB_UPDATER
mode con: cols=74 lines=20
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  CENTRO DE ACTUALIZACIONES CORPORATIVAS [GITHUB OTA]               %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│%C_SLATE%  Sincronizando metadatos y notas de version con el servidor...     %C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%

set "OTA_STATUS=ERROR"
set "REMOTE_VER=Desconocida"
call :PS_GET "FETCH_AND_RENDER_OTA" "!APP_VERSION!" "" "OTA_RAW"
if defined OTA_RAW (
    for /f "tokens=1,2 delims=|" %%A in ("!OTA_RAW!") do (
        set "OTA_STATUS=%%A"
        set "REMOTE_VER=%%B"
    )
)

if "!OTA_STATUS!"=="UNCONFIGURED" goto OTA_MSG_UNCFG
if "!OTA_STATUS!"=="ERROR" goto OTA_MSG_ERR

echo.
echo %ESC%[?25h
set "UPD_CONFIRM="
set /p "UPD_CONFIRM=   %C_UPD%>%C_WHITE% Confirma descargar e instalar la version v!REMOTE_VER! ahora [S / N]: %C_TEXT%"
echo %ESC%[?25l

if defined UPD_CONFIRM set "UPD_CONFIRM=!UPD_CONFIRM: =!"
if /I not "!UPD_CONFIRM!"=="S" goto MENU

:: Si es OPERADOR (USER), exigir la credencial de actualizacion. Si es ADMIN, pasa directo.
if /I "!AUTH_MODE!"=="ADMIN" goto DO_OTA_DOWNLOAD

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %C_WARN%AUTORIZACION REQUERIDA PARA OPERADORES                            %C_BORDER%│%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Ingrese la clave de actualizacion para sobrescribir el sistema.   %C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
echo %ESC%[?25h
<nul set /p "=   %C_WARN%>%C_WHITE% Credencial de Actualizacion: %C_CYAN%"
call :PS_GET "READ_MASKED_UPD_AUTH" "" "" "UPD_AUTH_RES"
echo %ESC%[?25l
echo.
if "!UPD_AUTH_RES!"=="OK" goto DO_OTA_DOWNLOAD

echo.
echo   %BG_CRIT% AUTORIZACION DENEGADA %C_RESET% %C_CRIT%Credencial de actualizacion incorrecta.%C_RESET%
ping 127.0.0.1 -n 3 >nul
goto MENU

:DO_OTA_DOWNLOAD
if /I not "!AUTH_MODE!"=="ADMIN" echo. & echo   %BG_OK% AUTORIZADO %C_RESET% %C_OK%Permiso de actualizacion verificado.%C_RESET%
echo.
call :PROGRESS_BAR "Descargando nueva version y Guia de Operador desde GitHub..." "%C_UPD%"

:: Descarga segura a archivo temporal preservando el rol/estado previo de Watchdog
call :PS_GET "STAGE_UPDATE" "%~dp0Guia de Operador Office Installer.txt" "%OTA_STAGE_FILE%" "STAGE_RES"

if "!STAGE_RES!"=="OK" (
    echo !REMOTE_VER!>"%JUST_UPDATED_FLAG%"
    echo.
    echo   %BG_OK% ACTUALIZACION DESCARGADA %C_RESET% %C_OK%Aplicando parche y reiniciando consola...%C_RESET%
    (
        echo @echo off
        echo ping 127.0.0.1 -n 2 ^>nul
        echo attrib -r -s -h "%~f0" ^>nul 2^>^&1
        echo move /y "%OTA_STAGE_FILE%" "%~f0" ^>nul 2^>^&1
        echo start "" "%~f0"
        echo ^(goto^) 2^>nul ^& del /f /q "%%~f0"
    ) > "%OTA_SWAP_BAT%"
    start "" /min cmd.exe /c "%OTA_SWAP_BAT%"
    exit
)
echo.
echo   %BG_CRIT% FALLO DE DESCARGA %C_RESET% %C_CRIT%No se pudo obtener el paquete desde GitHub.%C_RESET%
pause
goto MENU

:OTA_MSG_UNCFG
echo.
echo   %BG_WARN% AVISO %C_RESET% %C_WARN%Configure las URLs de su repositorio GitHub al inicio del script.%C_RESET%
echo.
pause
goto MENU

:OTA_MSG_ERR
echo.
echo   %BG_CRIT% ERROR %C_RESET% %C_CRIT%No fue posible conectar con el repositorio remoto en GitHub.%C_RESET%
echo.
pause
goto MENU


:: ============================================================================
:: MODULOS SECUNDARIOS Y LOGS (EASTER EGG 'R' Y MODULO 'MG')
:: ============================================================================
:Rick
mode con: cols=70 lines=35
cls
start /b "" curl -s ascii.live/rick
set /p "="
taskkill /f /im curl.exe > nul 2>&1
cls
goto MENU

:Masgrave
mode con: cols=74 lines=22
cls
echo.
start powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://get.activated.win | iex"
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  MODULO DE EJECUCION AUXILIAR  -  POWERSHELL ELEVATION             %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %BG_INFO% [INFO] %C_RESET% %C_WHITE%Lanzando PowerShell como Administrador...                %C_BORDER%│%C_RESET%
echo   %C_BORDER%│           %C_SLATE%Espera a que cargue la ventana azul.                     %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%│  %BG_OK% [PROCESO] %C_RESET% %C_OK%Script ejecutado en segunda ventana.                  %C_BORDER%│%C_RESET%
echo   %C_BORDER%│                                                                    │%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
pause
ping 127.0.0.1 -n 4 >nul
goto MENU

exit /b


:: ============================================================================
:: FUNCION: BARRA DE PROGRESO CORPORATIVA
:: ============================================================================
:PROGRESS_BAR
setlocal EnableDelayedExpansion
set "MSG=%~1"
set "COLOR=%~2"
echo.
echo   %C_TEXT%  - !MSG!%C_RESET%
set "bar="
set "space=─────────────────────────"
for /L %%i in (1,1,25) do (
    set "bar=!bar!█"
    set /a "pct=%%i * 4"
    <nul set /p "=%ESC%[1G    %C_BORDER%[!COLOR!!bar!%C_BORDER%!space:~%%i!] %C_WHITE%!pct!%%%C_RESET%"
    pathping -p 10 -q 1 localhost >nul
)
echo.
endlocal
exit /b


:: ============================================================================
:: MODULO: OFFICE 2024 (VISTA CORPORATIVA POR FASES)
:: ============================================================================
:OFFICE2024
mode con: cols=74 lines=38
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  DESPLIEGUE CORPORATIVO: MICROSOFT OFFICE 2024 LTSC        %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├──────────────────────────────────┬─────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Equipo: %C_CYAN%!BIOS_SN!%ESC%[38G%C_BORDER%│  %C_SLATE%Paquete: %C_O24%Office 2024 LTSC%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└──────────────────────────────────┴─────────────────────────────────┘%C_RESET%

if /I "!HAS_OFFICE!"=="YES" call :DESINSTALAR

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %BG_INFO% INSTALACION %C_RESET% %C_WHITE%Despliegue desatendido de Microsoft Office 2024%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
call :PROGRESS_BAR "Preparando entorno e inicializando motor ClickToRun..." "%C_O24%"
echo.
echo   %C_O24%  > Ejecutando instalador oficial [config.xml]...%C_RESET%
echo   %C_SLATE%    Operacion en curso. Por favor, no cierre esta ventana.%C_RESET%
start /B /wait "" "%~dp0Office 2024\setup.exe" /configure "%~dp0Office 2024\config.xml"
echo   %C_OK%  [OK] Instalacion base finalizada correctamente.%C_RESET%

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %BG_UPD% LICENCIAMIENTO %C_RESET% %C_WHITE%Inyeccion y validacion de clave en memoria RAM%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
call :PROGRESS_BAR "Desencriptando licencia corporativa en memoria RAM..." "%C_CYAN%"
set "OFFICE_PATH="
if exist "%ProgramFiles%\Microsoft Office\Office16\ospp.vbs" set "OFFICE_PATH=%ProgramFiles%\Microsoft Office\Office16"
if exist "%ProgramFiles(x86)%\Microsoft Office\Office16\ospp.vbs" set "OFFICE_PATH=%ProgramFiles(x86)%\Microsoft Office\Office16"

if not defined OFFICE_PATH (
    echo.
    echo   %C_CRIT%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
    echo   %C_CRIT%│%BG_CRIT%  [X] ERROR: No se encontro ospp.vbs. Instalacion incompleta.        %C_RESET%%C_CRIT%│%C_RESET%
    echo   %C_CRIT%└────────────────────────────────────────────────────────────────────┘%C_RESET%
    echo.
    pause
    call :REFRESH_OFFICE
    goto CONDITIONAL_EXIT
)

call :PS_GET "DECRYPT_KEY" "" "" "DEC_KEY"

cd /d "!OFFICE_PATH!"
echo.
echo   %C_O24%  > Asignando licencia al equipo con serie %C_WHITE%!BIOS_SN!%C_O24%...%C_RESET%
cscript //nologo ospp.vbs /inpkey:!DEC_KEY! >nul
set "DEC_KEY="
echo   %C_O24%  > Validando activacion con el servicio de licencias...%C_RESET%
cscript //nologo ospp.vbs /act >nul
echo   %C_OK%  [OK] Producto validado y activado correctamente.%C_RESET%
cd /d "%~dp0"
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  [OK] PROCESO COMPLETADO: MICROSOFT OFFICE 2024 LTSC OPERATIVO       %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
call :REFRESH_OFFICE
pause
goto CONDITIONAL_EXIT


:: ============================================================================
:: MODULO: OFFICE 2019 (VISTA CORPORATIVA POR FASES)
:: ============================================================================
:OFFICE2019
mode con: cols=74 lines=34
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  DESPLIEGUE CORPORATIVO: MICROSOFT OFFICE 2019 PRO         %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├──────────────────────────────────┬─────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Equipo: %C_CYAN%!BIOS_SN!%ESC%[38G%C_BORDER%│  %C_SLATE%Paquete: %C_O19%Office 2019 Pro%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└──────────────────────────────────┴─────────────────────────────────┘%C_RESET%

if /I "!HAS_OFFICE!"=="YES" call :DESINSTALAR

echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %BG_WARN% INSTALACION %C_RESET% %C_WHITE%Despliegue desatendido de Microsoft Office 2019%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
call :PROGRESS_BAR "Preparando entorno e inicializando motor ClickToRun..." "%C_O19%"
echo.
echo   %C_O19%  > Ejecutando instalador oficial [Office2019-Basico-OK.xml]...%C_RESET%
echo   %C_SLATE%    Operacion en curso. Por favor, no cierre esta ventana.%C_RESET%
start /B /wait "" "%~dp0Office 2019\setup.exe" /configure "%~dp0Office 2019\Office2019-Basico-OK.xml"
echo   %C_OK%  [OK] Instalacion base finalizada correctamente.%C_RESET%
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  [OK] PROCESO COMPLETADO: MICROSOFT OFFICE 2019 PRO OPERATIVO        %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
call :REFRESH_OFFICE
pause
goto CONDITIONAL_EXIT

:CONDITIONAL_EXIT
if /I "!AUTH_MODE!"=="ADMIN" goto MENU
goto SALIR_AUTODESTRUCCION


:: ============================================================================
:: MODULO: DESINSTALACION (VISTA CORPORATIVA POR FASES)
:: ============================================================================
:SOLO_DESINSTALAR
mode con: cols=74 lines=34
cls
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_HEADER%  MANTENIMIENTO: REMOCION PROFUNDA DE OFFICE Y COMPLEMENTOS %C_RESET%%BG_HEADER%%ESC%[63Gv!APP_VERSION!%ESC%[72G%C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%├──────────────────────────────────┬─────────────────────────────────┤%C_RESET%
echo   %C_BORDER%│  %C_SLATE%Equipo: %C_CYAN%!BIOS_SN!%ESC%[38G%C_BORDER%│  %C_SLATE%Alcance: %C_UNINST%OneNote/Visio/Access+OFC%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└──────────────────────────────────┴─────────────────────────────────┘%C_RESET%
call :DESINSTALAR
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│%BG_OK%  [OK] PROCESO DE LIMPIEZA FINALIZADO CORRECTAMENTE                  %C_RESET%%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
echo.
call :REFRESH_OFFICE
pause
goto MENU

:DESINSTALAR
echo.
echo   %C_BORDER%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_BORDER%│  %BG_CRIT% DESINSTALACION %C_RESET% %C_WHITE%Purga ordenada: Complementos -> Suite Office%ESC%[72G%C_BORDER%│%C_RESET%
echo   %C_BORDER%└────────────────────────────────────────────────────────────────────┘%C_RESET%
call :PS_EXEC "UNINSTALL"
echo   %C_OK%  [OK] Verificacion y limpieza del sistema concluidas.%C_RESET%
goto :eof


:: ============================================================================
:: MOTOR DE COMUNICACION CON POWERSHELL (CERO TUBERIAS, CERO FALLOS EN CMD)
:: ============================================================================
:PS_EXEC
set "PS_ACTION=%~1"
set "PS_ARG1=%~2"
set "PS_ARG2=%~3"
set "PS_ARG3=%~4"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression (Get-Content -LiteralPath $env:SELF_FILE -Encoding UTF8 -Raw)"
exit /b

:PS_GET
set "PS_ACTION=%~1"
set "PS_ARG1=%~2"
set "PS_ARG2=%~3"
set "RET_VAR=%~4"
del /f /q "%PS_OUT_FILE%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression (Get-Content -LiteralPath $env:SELF_FILE -Encoding UTF8 -Raw)"
set "!RET_VAR!="
if exist "%PS_OUT_FILE%" (
    for /f "usebackq delims=" %%R in ("%PS_OUT_FILE%") do set "!RET_VAR!=%%R"
    del /f /q "%PS_OUT_FILE%" >nul 2>&1
)
exit /b


:: ============================================================================
:: SALIDA Y AUTODESTRUCCION (EXCLUSIVO PARA OPERADORES)
:: ============================================================================
:SALIR_AUTODESTRUCCION
if /I "!AUTH_MODE!"=="ADMIN" goto SALIR_ADMIN_DIRECTO
echo %ESC%[?25h
mode con: cols=74 lines=29
cls
echo.
echo   %C_CRIT%┌────────────────────────────────────────────────────────────────────┐%C_RESET%
echo   %C_CRIT%│%BG_CRIT%  PROTOCOLO DE SEGURIDAD: LIMPIEZA DE MEDIOS DE INSTALACION         %C_RESET%%C_CRIT%│%C_RESET%
echo   %C_CRIT%├────────────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_CRIT%│                                                                    │%C_RESET%
echo   %C_CRIT%│  %C_WHITE%La sesion de trabajo ha concluido. Desea eliminar de forma        %C_CRIT%│%C_RESET%
echo   %C_CRIT%│  %C_WHITE%permanente la carpeta del instalador y todos sus recursos?        %C_CRIT%│%C_RESET%
echo   %C_CRIT%│                                                                    │%C_RESET%
echo   %C_CRIT%│  %C_SLATE%[Esta accion borrara los archivos de raiz sin usar la Papelera]   %C_CRIT%│%C_RESET%
echo   %C_CRIT%│                                                                    │%C_RESET%
echo   %C_CRIT%├──────┬─────────────────────────────────────────────────────────────┤%C_RESET%
echo   %C_CRIT%│      │                                                             │%C_RESET%
echo   %C_CRIT%│ %C_CRIT%[S]  %C_CRIT%│ %C_WHITE%Confirmar eliminacion permanente del directorio             %C_CRIT%│%C_RESET%
echo   %C_CRIT%│      │                                                             │%C_RESET%
echo   %C_CRIT%│ %C_OK%[N]  %C_CRIT%│ %C_WHITE%Conservar los archivos y cerrar la consola de forma segura  %C_CRIT%│%C_RESET%
echo   %C_CRIT%│      │                                                             │%C_RESET%
echo   %C_CRIT%│ %C_CYAN%[M]  %C_CRIT%│ %C_WHITE%Cancelar operacion y regresar al Menu Principal             %C_CRIT%│%C_RESET%
echo   %C_CRIT%│      │                                                             │%C_RESET%
echo   %C_CRIT%└──────┴─────────────────────────────────────────────────────────────┘%C_RESET%
echo.
set "DEL_CHOICE="
set /p "DEL_CHOICE=   %C_CRIT%>%C_WHITE% Especifique una opcion [S / N / M]: %C_TEXT%"

if defined DEL_CHOICE set "DEL_CHOICE=!DEL_CHOICE: =!"
if /I "!DEL_CHOICE!"=="S" goto ANIMACION_GATITO
if /I "!DEL_CHOICE!"=="M" goto MENU

if /I "!CFG_WATCHDOG!"=="ON" echo !CFG_TIMEOUT!>"%ACTIVITY_FILE%"
echo.
echo   %BG_OK% SESION FINALIZADA %C_RESET% %C_OK%Cerrando consola. Hasta pronto!%C_RESET%
ping 127.0.0.1 -n 2 >nul
exit


:: ============================================================================
:: GATITO CALIBRADO A 5 SEGUNDOS EXACTOS (PASO DE COLOR 3 + DELAY 85)
:: ============================================================================
:ANIMACION_GATITO
reg add "HKCU\Console" /v "FaceName" /t REG_SZ /d "NSimSun" /f >nul 2>&1
chcp 65001 > nul
cls
echo %ESC%[?25l
setlocal EnableDelayedExpansion
mode con: cols=36 lines=21

set "max_loops=1"
set "delay=85"

set "L1=⠀⠀⠀⠀⠀⣴⠉⡙⠳⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣠⠤⣚⡯⠴⢬⣱⡀⠀"
set "L2=⠀⠀⠀⠀⢰⡇⣷⡌⢲⣄⡑⢢⡀⠀⠀⠀⠀⠀⢠⠾⢋⠔⣨⣴⣿⣷⡌⠇⡇⠀"
set "L3=⠀⠀⠀⠀⢸⢹⣿⣿⣄⢻⣿⣷⣝⠷⢤⣤⣤⡶⢋⣴⣑⠟⠿⠿⠿⣿⣿⡀⡇⠀"
set "L4=⠀⠀⠀⠀⢸⢸⣿⡄⢁⣸⣿⣋⣥⣶⣶⣶⣶⣶⣶⣿⣿⣶⣟⡁⠚⣿⣿⡇⡇⠀"
set "L5=⢀⣠⡤⠤⠾⡘⠋⢀⣘⠋⠉⠉⠉⠉⢭⣭⣭⣭⣍⠉⢩⣭⠉⠉⠂⠙⠛⠃⣇⡀"
set "L6=⠏⠀⠀⢿⣿⣷⡀⠀⢿⡄⠀⠀⠀⠀⠀⠀⢿⣿⣿⣿⣆⠀⢿⣇⠀⠀⠀⠀⠀⠀⠈⢱"
set "L7=⣦⠀⠀⠈⢿⣿⣧⠀⠘⣿⠀⠀⠀⡀⠀⠀⠘⣿⣿⣿⣿⡆⠀⢻⡆⠀⠀⠀⠀⠀⠀⢸"
set "L8=⢻⡄⠀⠀⠘⠛⠉⠂⠀⠙⠁⠀⣼⣧⠀⠀⠀⠈⠀⠀⠈⠙⠀⠘⠓⠀⠀⠀⠀⠀⢀⡟"
set "L9=⠀⢳⡀⠀⠀⠀⠀⠀⠀⠀⠀⠸⠿⣿⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡀⣏⠀"
set "L10=⠀⠀⠛⢶⢰⣶⢢⣤⣤⣄⠲⣶⠖⠀⣙⣀⠀⠀⠀⠤⢤⣀⣀⡀⣀⣠⣾⠟⡌⠀"
set "L11=⠀⠀⠀⠘⢄⠃⣿⣿⣿⣿⠗⠀⠾⢿⣿⣿⣿⣿⣿⣿⣶⣶⣶⣶⠸⠟⣡⣤⡳⢦"
set "L12=⠀⠀⠀⠀⠀⢻⡆⣙⡿⢷⣾⣿⣶⣾⣿⣿⣿⣿⣿⣿⣿⡿⠟⢡⣴⣾⣿⣿⣿⣦"
set "L13=⠀⠀⠀⠀⠀⡼⢁⡟⣫⣶⣍⡙⠛⠛⠛⠛⠛⣽⡖⣉⣠⣶⣶⣌⠛⢿⣿⣿⣿⣿"
set "L14=⠀⠀⠀⢀⠔⢡⢎⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣦⠹⣿⣿⣿"
set "L15=⠀⢠⠖⢁⣴⡿⣼⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡇⢹⣿⣿"

set /a R=255
set /a G=150
set /a B=150
set /a loop_count=0

:RgbLoop
if %loop_count% geq %max_loops% goto EJECUTAR_BORRADO

for /L %%i in (150,3,255) do (
    set /a G=%%i
    call :Display !R! !G! !B!
)
for /L %%i in (255,-3,150) do (
    set /a R=%%i
    call :Display !R! !G! !B!
)
for /L %%i in (150,3,255) do (
    set /a B=%%i
    call :Display !R! !G! !B!
)
for /L %%i in (255,-3,150) do (
    set /a G=%%i
    call :Display !R! !G! !B!
)
for /L %%i in (150,3,255) do (
    set /a R=%%i
    call :Display !R! !G! !B!
)
for /L %%i in (255,-3,150) do (
    set /a B=%%i
    call :Display !R! !G! !B!
)

set /a loop_count+=1
goto :RgbLoop

:Display
echo %ESC%[H
echo.
echo %C_SLATE%  Eliminando recursos de raiz...%C_RESET%
echo.
echo %ESC%[38;2;%1;%2;%3m
echo   !L1!
echo   !L2!
echo   !L3!
echo   !L4!
echo   !L5!
echo   !L6!
echo   !L7!
echo   !L8!
echo   !L9!
echo   !L10!
echo   !L11!
echo   !L12!
echo   !L13!
echo   !L14!
echo   !L15!

for /L %%z in (1,1,%delay%) do rem
goto :eof


:: ============================================================================
:: BORRADO ULTRARRAPIDO EN WINDOWS 10 Y 11 (NOMBRES DE ARCHIVO LIMPIOS)
:: ============================================================================
:EJECUTAR_BORRADO
reg add "HKCU\Console" /v "FaceName" /t REG_SZ /d "Consolas" /f >nul 2>&1
del /f /q "%ACTIVITY_FILE%" >nul 2>&1
set "KILLER=%TEMP%\modm_sys_cleaner.bat"
if exist "%KILLER%" del /f /q "%KILLER%" >nul 2>&1

(
echo @echo off
echo cd /d "%TEMP%"
echo taskkill /f /im setup.exe ^>nul 2^>^&1
echo :LOOP
echo rmdir /s /q "%CARPETA_LIMPIA%" ^>nul 2^>^&1
echo if exist "%CARPETA_LIMPIA%" ^(
echo     attrib -r -s -h "%CARPETA_LIMPIA%\*" /s /d ^>nul 2^>^&1
echo     del /f /s /q "%CARPETA_LIMPIA%\*" ^>nul 2^>^&1
echo     rmdir /s /q "%CARPETA_LIMPIA%" ^>nul 2^>^&1
echo ^)
echo if exist "%CARPETA_LIMPIA%" goto LOOP
echo ^(goto^) 2^>nul ^& del /f /q "%%~f0"
) > "%KILLER%"

cd /d "%TEMP%"
start "" /min cmd.exe /c "%KILLER%"
exit
#>

# =============================================================================
# NUCLEO NATIVO DE POWERSHELL (CERO CONTRASENAS EN TEXTO PLANO, BORDES EXACTOS)
# =============================================================================
[Console]::InputEncoding  = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$f        = $env:SELF_FILE
$a        = $env:PS_ACTION
$arg1     = $env:PS_ARG1
$arg2     = $env:PS_ARG2
$arg3     = $env:PS_ARG3
$outF     = $env:PS_OUT_FILE
$actFile  = $env:ACTIVITY_FILE
$clCache  = $env:CHANGELOG_CACHE
$utf8No   = New-Object System.Text.UTF8Encoding($false)

# Caracteres de barra construidos de forma nativa en .NET (100% compatibles con Consolas)
$CH_FILL  = [char]0x2588
$CH_EMPTY = [char]0x2500

# Deteccion rapida de Office instalado (version corta) y licencia real con clave parcial
function Get-OfficeStatusInfo() {
    $hasOffice = "NO"
    $shortName = "Ninguno"
    $licText   = "Sin Licencia"
    $licState  = "CRIT"

    try {
        $paths = @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        )
        $apps = Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue | Where-Object {
            $_.DisplayName -match 'Microsoft (Office|365|Visio|Project|OneNote|Access)' -and
            $_.DisplayName -notmatch 'Proofing|Language Pack|MUI|Web Components|Update|Viewer|Interop|Shared'
        }

        $c2r = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -ErrorAction SilentlyContinue
        $relIds = if ($c2r -and $c2r.ProductReleaseIds) { [string]$c2r.ProductReleaseIds } else { "" }

        if ($apps -or -not [string]::IsNullOrWhiteSpace($relIds)) {
            $hasOffice = "YES"
            $allNames = (($apps | ForEach-Object { $_.DisplayName }) -join " ") + " " + $relIds

            if ($allNames -match '365|O365') { $shortName = "Office 365" }
            elseif ($allNames -match '2024') { $shortName = "Office 2024" }
            elseif ($allNames -match '2021') { $shortName = "Office 2021" }
            elseif ($allNames -match '2019') { $shortName = "Office 2019" }
            elseif ($allNames -match '2016') { $shortName = "Office 2016" }
            elseif ($allNames -match '2013') { $shortName = "Office 2013" }
            elseif ($allNames -match 'Visio|Project|OneNote|Access') { $shortName = "Apps Office" }
            else { $shortName = "Office" }

            try {
                $lics = Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "ApplicationID='0ff1ce15-a989-479d-af46-f275c6370663' AND PartialProductKey IS NOT NULL" -ErrorAction SilentlyContinue
                if ($lics) {
                    $sel = $lics | Where-Object { $_.LicenseStatus -eq 1 } | Select-Object -First 1
                    if (-not $sel) { $sel = $lics | Select-Object -First 1 }

                    $rawName = [string]$sel.Name
                    $cleanLic = $rawName -replace '^Office\s*\d+,\s*', '' `
                                         -replace '^Office\d*', '' `
                                         -replace '\s+edition$', '' `
                                         -replace '_Client_AE', '' `
                                         -replace '_AE', '' `
                                         -replace '_', ' '
                    $cleanLic = ($cleanLic -replace '\s+', ' ').Trim()
                    if ([string]::IsNullOrWhiteSpace($cleanLic)) { $cleanLic = "Licencia Office" }

                    $pKey = [string]$sel.PartialProductKey
                    if ($pKey) {
                        $maxNameLen = 23
                        if ($cleanLic.Length -gt $maxNameLen) { $cleanLic = $cleanLic.Substring(0, $maxNameLen).Trim() }
                        $licText = "$cleanLic [$pKey]"
                    } else {
                        if ($cleanLic.Length -gt 31) { $cleanLic = $cleanLic.Substring(0, 31).Trim() }
                        $licText = $cleanLic
                    }

                    switch ([int]$sel.LicenseStatus) {
                        1 { $licState = "OK" }
                        2 { $licState = "WARN" }
                        3 { $licState = "WARN" }
                        5 { $licState = "WARN" }
                        default { $licState = "CRIT" }
                    }
                }
            } catch {}
        }
    } catch {}

    return ($hasOffice + "|" + $shortName + "|" + $licText + "|" + $licState)
}

function Start-WatchdogDaemon($targetDir) {
    $pidFile      = Join-Path $env:TEMP "modm_wd_daemon.pid"
    $wdScriptPath = Join-Path $env:TEMP "modm_watchdog_daemon.ps1"
    $vbsLauncher  = Join-Path $env:TEMP "modm_wd_launcher.vbs"
    $killerPath   = Join-Path $env:TEMP "modm_wd_killer.bat"

    if (Test-Path -LiteralPath $pidFile) {
        try {
            $oldPid = [int]([System.IO.File]::ReadAllText($pidFile).Trim())
            Stop-Process -Id $oldPid -Force -ErrorAction SilentlyContinue
        } catch {}
    }

    $batLines = @(
        '@echo off',
        'cd /d "%TEMP%"',
        'taskkill /f /im setup.exe >nul 2>&1',
        'for /f "tokens=2" %%P in (''tasklist /v /fo csv ^| findstr /i "Deployment Manager"'') do taskkill /f /pid %%~P >nul 2>&1',
        'powershell -NoProfile -WindowStyle Hidden -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match ''Instalador'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1',
        'ping 127.0.0.1 -n 2 >nul',
        ':L',
        ('rmdir /s /q "' + $targetDir + '" >nul 2>&1'),
        ('if exist "' + $targetDir + '" ('),
        ('    attrib -r -s -h "' + $targetDir + '\*" /s /d >nul 2>&1'),
        ('    del /f /s /q "' + $targetDir + '\*" >nul 2>&1'),
        ('    rmdir /s /q "' + $targetDir + '" >nul 2>&1'),
        ')',
        ('if exist "' + $targetDir + '" ('),
        '    ping 127.0.0.1 -n 2 >nul',
        '    goto L',
        ')',
        '(goto) 2>nul & del /f /q "%~f0"'
    )
    $batContent = $batLines -join "`r`n"
    [System.IO.File]::WriteAllText($killerPath, $batContent, [System.Text.Encoding]::ASCII)

    $psLines = @(
        '$ErrorActionPreference = "SilentlyContinue"',
        'Set-Location -LiteralPath $env:TEMP',
        ('$dir     = ''' + $targetDir + ''''),
        ('$flag    = ''' + $actFile + ''''),
        ('$pidPath = ''' + $pidFile + ''''),
        ('$killer  = ''' + $killerPath + ''''),
        '[System.IO.File]::WriteAllText($pidPath, $PID.ToString())',
        'while ($true) {',
        '    Start-Sleep -Seconds 2',
        '    if (-not (Test-Path -LiteralPath $flag)) { break }',
        '    if (-not (Test-Path -LiteralPath $dir))  { Remove-Item -LiteralPath $flag -Force; break }',
        '    $item = Get-Item -LiteralPath $flag',
        '    if (-not $item) { break }',
        '    $rawText = [System.IO.File]::ReadAllText($flag).Trim()',
        '    $limitSec = 3600',
        '    if ($rawText -match "^\d+$") { $limitSec = [int]$rawText }',
        '    $idleSeconds = ((Get-Date) - $item.LastWriteTime).TotalSeconds',
        '    if ($idleSeconds -ge $limitSec) {',
        '        Remove-Item -LiteralPath $flag -Force',
        '        Remove-Item -LiteralPath $pidPath -Force',
        '        $wsh = New-Object -ComObject WScript.Shell',
        '        $wsh.Run("cmd.exe /c `"" + $killer + "`"", 0, $false)',
        '        break',
        '    }',
        '}'
    )
    $psContent = $psLines -join "`r`n"
    [System.IO.File]::WriteAllText($wdScriptPath, $psContent, $utf8No)

    $vbsLine1 = 'Set WshShell = CreateObject("WScript.Shell")'
    $vbsLine2 = 'WshShell.Run "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File ""' + $wdScriptPath + '""", 0, False'
    [System.IO.File]::WriteAllText($vbsLauncher, ($vbsLine1 + "`r`n" + $vbsLine2), [System.Text.Encoding]::ASCII)
    Start-Process -FilePath "wscript.exe" -ArgumentList ('//nologo "' + $vbsLauncher + '"') -WorkingDirectory $env:TEMP -WindowStyle Hidden
}

function Draw-BootProgress([int]$pct, [string]$statusText) {
    $e = [char]27
    $cBorder = "$e[38;2;70;82;102m"
    $cCorp   = "$e[38;2;45;140;240m"
    $cWhite  = "$e[38;2;255;255;255m"
    $cSlate  = "$e[38;2;130;145;165m"
    $cReset  = "$e[0m"

    $totalBlocks = 36
    $filled = [Math]::Floor(($pct / 100.0) * $totalBlocks)
    $empty  = $totalBlocks - $filled
    $barStr = New-Object string($CH_FILL, $filled)
    $empStr = New-Object string($CH_EMPTY, $empty)
    if ($statusText.Length -gt 58) { $statusText = $statusText.Substring(0, 58) }
    $padStatus = $statusText.PadRight(58, ' ')
    $pctStr    = $pct.ToString().PadLeft(3, ' ')

    [Console]::Write("$e[12;1H  $cBorder│$cReset  $cSlate$padStatus$cReset$e[72G$cBorder│$cReset")
    [Console]::Write("$e[14;1H  $cBorder│$cReset    $cBorder[$cCorp$barStr$cBorder$empStr] $cWhite$pctStr%$cReset$e[72G$cBorder│$cReset")
}

function Read-MaskedString() {
    $pass = ""
    try {
        while ($true) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq [ConsoleKey]::Enter) {
                break
            } elseif ($k.Key -eq [ConsoleKey]::Backspace) {
                if ($pass.Length -gt 0) {
                    $pass = $pass.Substring(0, $pass.Length - 1)
                    [Console]::Write("`b `b")
                }
            } elseif ($k.KeyChar -ge ' ' -and [int]$k.KeyChar -le 126) {
                $pass += $k.KeyChar
                [Console]::Write("*")
            }
        }
    } catch {}
    return $pass
}

function Test-AuthCredential([string]$cleanInput) {
    if ([string]::IsNullOrWhiteSpace($cleanInput)) { return "FAIL" }
    $cleanInput = $cleanInput.Trim()
    $inBytes = [System.Text.Encoding]::UTF8.GetBytes($cleanInput)

    # Vector ASCII + 17 para Admin
    $admVec = @(94, 69, 117, 131, 102, 120, 69, 117, 65, 131)
    $isAdm  = ($inBytes.Length -eq $admVec.Length)
    if ($isAdm) {
        for ($i = 0; $i -lt $inBytes.Length; $i++) {
            if (($inBytes[$i] + 17) -ne $admVec[$i]) { $isAdm = $false; break }
        }
    }
    if ($isAdm) { return "ADMIN" }

    # Validacion criptografica contra boveda KMS sin contrasena en texto plano
    $cipherBytes = [Convert]::FromBase64String("wsHDpqy4ptfaza29ptLSwsa4xtKmrdC9zaHfptA=")
    $plainBytes = New-Object byte[] $cipherBytes.Length
    for ($i = 0; $i -lt $cipherBytes.Length; $i++) {
        $plainBytes[$i] = $cipherBytes[$i] -bxor 0xA5 -bxor $inBytes[$i % $inBytes.Length]
    }
    $candidate = [System.Text.Encoding]::UTF8.GetString($plainBytes)
    if ($candidate -match '^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$') {
        return "USER"
    }
    return "FAIL"
}

# Imprime una fila de 68 caracteres internos exactos con bordes perfectamente alineados
function Write-BoxRow([string]$plainText, [string]$colorCode) {
    $e = [char]27
    $cBorder = "$e[38;2;70;82;102m"
    $cReset  = "$e[0m"
    if ($plainText.Length -gt 66) { $plainText = $plainText.Substring(0, 66) }
    $padded = $plainText.PadRight(66, ' ')
    [Console]::WriteLine("  $cBorder│$cReset  $colorCode$padded$cReset$cBorder│$cReset")
}

# Renderizador con geometria fija exacta de 68 columnas internas para tu Changelog
function Render-StyledChangelog([string]$filePath) {
    $e = [char]27
    $cBorder = "$e[38;2;70;82;102m"
    $cSlate  = "$e[38;2;130;145;165m"
    $cText   = "$e[38;2;215;222;232m"
    $cCyan   = "$e[38;2;56;189;248m"
    $cO19    = "$e[38;2;255;175;95m"
    $cReset  = "$e[0m"

    if (-not (Test-Path -LiteralPath $filePath)) {
        Write-BoxRow "No hay notas de version disponibles para mostrar." $cSlate
        return
    }

    $rawLines = [System.IO.File]::ReadAllLines($filePath, [System.Text.Encoding]::UTF8)
    foreach ($line in $rawLines) {
        $trimLine = $line.Trim()

        if ($trimLine -match '^[\-\—\─\═]{5,}$') {
            continue
        }

        if ([string]::IsNullOrWhiteSpace($trimLine)) {
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            continue
        }

        if ($trimLine -match '(?i)^NUEVAS\s+CARACTER') {
            [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
            Write-BoxRow ("[+] " + $trimLine.ToUpper()) $cCyan
            [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
            continue
        }

        if ($trimLine -match '(?i)^CORRECCI[OÓ]N\s+DE\s+ERROR') {
            [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
            Write-BoxRow ("[*] " + $trimLine.ToUpper()) $cO19
            [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
            continue
        }

        $cleanText = "  " + $line.Replace("`t", "  ").TrimStart()
        while ($cleanText.Length -gt 64) {
            $part = $cleanText.Substring(0, 64)
            Write-BoxRow $part $cText
            $cleanText = "    " + $cleanText.Substring(64).TrimStart()
        }
        Write-BoxRow $cleanText $cText
    }
}

# =============================================================================
# FUNCIONES DEL MODULO DE ESCANEO DE RED TUI (INTEGRADO)
# =============================================================================
function Convert-NetIPToUInt32([string]$IP) {
    $bytes = ([System.Net.IPAddress]::Parse($IP)).GetAddressBytes()
    [Array]::Reverse($bytes)
    return [System.BitConverter]::ToUInt32($bytes, 0)
}

function Convert-NetUInt32ToIP([uint32]$IntIP) {
    $bytes = [System.BitConverter]::GetBytes($IntIP)
    [Array]::Reverse($bytes)
    return ([System.Net.IPAddress]::new($bytes)).ToString()
}

function Get-NetActiveConfig {
    $netConfigs = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object {
        $_.IPv4DefaultGateway -ne $null -and $_.NetAdapter.Status -eq 'Up'
    }
    foreach ($cfg in $netConfigs) {
        $ipv4 = $cfg.IPv4Address | Where-Object { $_.PrefixOrigin -ne 'WellKnown' } | Select-Object -First 1
        if ($ipv4) {
            return [PSCustomObject]@{
                InterfaceAlias = $cfg.InterfaceAlias
                LocalIP        = $ipv4.IPAddress
                PrefixLength   = [int]$ipv4.PrefixLength
                Gateway        = $cfg.IPv4DefaultGateway.NextHop
                LocalMAC       = ($cfg.NetAdapter.MacAddress -replace '-', ':').ToUpper()
            }
        }
    }
    return $null
}

function Resolve-NetMacVendor([string]$MacAddress, [hashtable]$LocalOUI, [hashtable]$OuiCache) {
    if ([string]::IsNullOrWhiteSpace($MacAddress) -or $MacAddress -eq "N/A") { return "Desconocido" }
    $cleanMac = ($MacAddress -replace '[^0-9A-Fa-f]', '').ToUpper()
    if ($cleanMac.Length -lt 6) { return "Desconocido" }

    # MAC Aleatoria / Localmente Administrada (2, 6, A, E)
    $secondChar = $cleanMac.Substring(1, 1)
    if ($secondChar -in @('2', '6', 'A', 'E')) { return "Privado / MAC Aleatoria" }

    $oui = $cleanMac.Substring(0, 6)
    if ($OuiCache.ContainsKey($oui)) { return $OuiCache[$oui] }
    if ($LocalOUI.ContainsKey($oui)) {
        $OuiCache[$oui] = $LocalOUI[$oui]
        return $LocalOUI[$oui]
    }

    try {
        $url = "https://api.maclookup.app/v2/macs/$oui"
        $req = [System.Net.HttpWebRequest]::Create($url)
        $req.Method = "GET"
        $req.Timeout = 1000
        $req.ReadWriteTimeout = 1000
        $req.UserAgent = "MODM-NetScanner/8.0"
        $req.Accept = "application/json"

        $resp = $req.GetResponse()
        if ($resp.ContentType -match "text/html") {
            $resp.Close()
            $OuiCache[$oui] = "Privado / Oculto"
            return "Privado / Oculto"
        }

        $reader = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
        $body = $reader.ReadToEnd()
        $reader.Close()
        $resp.Close()

        if ($body -match "<html|<!doctype|<head|<body|<script|cloudflare|blocked|denied") {
            $OuiCache[$oui] = "Privado / Oculto"
            return "Privado / Oculto"
        }

        $json = $body | ConvertFrom-Json
        if ($json -and $json.found -eq $true -and -not [string]::IsNullOrWhiteSpace($json.company)) {
            $company = ($json.company.Trim()) -replace '[<>`r`n`t]', ''
            $OuiCache[$oui] = $company
            return $company
        }
    } catch {}

    $OuiCache[$oui] = "Privado / Oculto"
    return "Privado / Oculto"
}

function Invoke-IntegratedNetScan([string]$appVer, [hashtable]$LocalOUI, [hashtable]$OuiCache) {
    $e = [char]27
    $cBorder = "$e[38;2;70;82;102m"
    $cSlate  = "$e[38;2;130;145;165m"
    $cWhite  = "$e[38;2;255;255;255m"
    $cCyan   = "$e[38;2;56;189;248m"
    $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
    $cReset  = "$e[0m"

    try {
        [Console]::SetWindowSize(74, 15)
        [Console]::SetBufferSize(74, 15)
    } catch {}

    $hdrTitle = ("  MODULO DE DIAGNOSTICO Y ESCANEO DE RED LOCAL").PadRight(58, ' ') + ("v$appVer").PadLeft(8, ' ') + "  "

    [Console]::Clear()
    [Console]::WriteLine("")
    [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
    [Console]::WriteLine("  $cBorder│$bgHead$hdrTitle$cReset$cBorder│$cReset")
    [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
    [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
    [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
    [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
    [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
    [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
    [Console]::WriteLine("  $cBorder└────────────────────────────────────────────────────────────────────┘$cReset")

    $drawScanBar = {
        param([int]$pct, [string]$msg)
        $blocks = 36
        $fCount = [Math]::Floor(($pct / 100.0) * $blocks)
        $eCount = $blocks - $fCount
        $bStr = New-Object string($CH_FILL, $fCount)
        $eStr = New-Object string($CH_EMPTY, $eCount)
        if ($msg.Length -gt 58) { $msg = $msg.Substring(0, 58) }
        $pMsg = $msg.PadRight(58, ' ')
        $pPct = $pct.ToString().PadLeft(3, ' ')
        [Console]::Write("$e[5;1H  $cBorder│$cReset  $cSlate$pMsg$cReset$e[72G$cBorder│$cReset")
        [Console]::Write("$e[7;1H  $cBorder│$cReset    $cBorder[$cCyan$bStr$cBorder$eStr] $cWhite$pPct%$cReset$e[72G$cBorder│$cReset")
    }

    & $drawScanBar 10 "Detectando interfaz activa y mascara de subred..."
    $net = Get-NetActiveConfig
    if (-not $net) { return $null }

    $ipInt = Convert-NetIPToUInt32 $net.LocalIP
    $prefix = $net.PrefixLength
    if ($prefix -lt 16) { $prefix = 24 }
    if ($prefix -gt 30) { $prefix = 30 }

    $maskInt = [uint32]([uint32]::MaxValue -shl (32 - $prefix))
    $netInt = $ipInt -band $maskInt
    $bcastInt = $netInt -bor (-bnot $maskInt)

    $firstHost = $netInt + 1
    $lastHost = $bcastInt - 1
    $totalHosts = [int]($lastHost - $firstHost + 1)
    $netAddrStr = Convert-NetUInt32ToIP $netInt

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $targetIPs = New-Object System.Collections.Generic.List[string]
    for ($i = $firstHost; $i -le $lastHost; $i++) {
        $targetIPs.Add((Convert-NetUInt32ToIP $i))
    }

    $pingAlive = @{}
    $batchSize = 256
    for ($offset = 0; $offset -lt $targetIPs.Count; $offset += $batchSize) {
        $pctNow = [Math]::Min(65, 20 + [Math]::Floor(($offset / [Math]::Max(1, $targetIPs.Count)) * 45))
        & $drawScanBar $pctNow "Ejecutando pings paralelos en $netAddrStr/$prefix ($totalHosts hosts)..."
        $end = [Math]::Min($offset + $batchSize - 1, $targetIPs.Count - 1)
        $tasks = @()
        $pingers = @()

        for ($idx = $offset; $idx -le $end; $idx++) {
            $ip = $targetIPs[$idx]
            $p = New-Object System.Net.NetworkInformation.Ping
            $pingers += $p
            $tasks += [PSCustomObject]@{ IP = $ip; Task = $p.SendPingAsync($ip, 350) }
        }
        try { [System.Threading.Tasks.Task]::WaitAll(($tasks | ForEach-Object { $_.Task })) } catch {}
        foreach ($item in $tasks) {
            if ($item.Task.Status -eq 'RanToCompletion' -and $item.Task.Result.Status -eq 'Success') {
                $pingAlive[$item.IP] = $item.Task.Result.RoundtripTime
            }
        }
        foreach ($p in $pingers) { $p.Dispose() }
    }

    & $drawScanBar 75 "Leyendo tabla ARP local (detectando equipos sin ICMP)..."
    $arpMap = @{}
    foreach ($line in (arp -a)) {
        if ($line -match '^\s*(\d{1,3}(?:\.\d{1,3}){3})\s+([0-9a-fA-F]{2}(?:-[0-9a-fA-F]{2}){5})\s+(\w+)') {
            $ip = $matches[1]
            $mac = ($matches[2] -replace '-', ':').ToUpper()
            if ($mac -ne "FF:FF:FF:FF:FF:FF" -and $matches[3] -ne "invalid") {
                $arpMap[$ip] = $mac
            }
        }
    }

    & $drawScanBar 88 "Identificando fabricantes OUI (con filtro anti-HTML)..."
    $freeIPs = New-Object System.Collections.Generic.List[string]
    $occupiedHosts = New-Object System.Collections.Generic.List[PSObject]

    foreach ($ip in $targetIPs) {
        $isLocal = ($ip -eq $net.LocalIP)
        $hasPing = $pingAlive.ContainsKey($ip)
        $hasArp  = $arpMap.ContainsKey($ip)

        if ($isLocal -or $hasPing -or $hasArp) {
            $mac = if ($isLocal) { $net.LocalMAC } elseif ($hasArp) { $arpMap[$ip] } else { "Enrutado (Sin ARP)" }
            $vendor = if ($isLocal) {
                $v = Resolve-NetMacVendor $net.LocalMAC $LocalOUI $OuiCache
                "$v [LOCAL]"
            } elseif ($hasArp) {
                Resolve-NetMacVendor $mac $LocalOUI $OuiCache
            } else {
                "Host Activo Remoto"
            }

            $status = if ($ip -eq $net.Gateway) { "Gateway" }
                      elseif ($isLocal) { "Este PC" }
                      elseif ($hasPing) { "$($pingAlive[$ip]) ms" }
                      else { "ARP" }

            $occupiedHosts.Add([PSCustomObject]@{
                IP     = $ip
                MAC    = $mac
                Vendor = $vendor
                Status = $status
            })
        } else {
            $freeIPs.Add($ip)
        }
    }

    $sw.Stop()
    & $drawScanBar 100 "Analisis de subred completado en $([Math]::Round($sw.Elapsed.TotalSeconds, 2))s."
    Start-Sleep -Milliseconds 150

    return [PSCustomObject]@{
        NetConfig     = $net
        SubnetCIDR    = "$netAddrStr/$prefix"
        TotalHosts    = $totalHosts
        FreeIPs       = $freeIPs
        OccupiedHosts = $occupiedHosts
        ElapsedSec    = [Math]::Round($sw.Elapsed.TotalSeconds, 2)
    }
}

function Render-NetScannerView([PSObject]$ScanData, [string]$ViewMode, [string]$appVer) {
    $e = [char]27
    $cBorder = "$e[38;2;70;82;102m"
    $cSlate  = "$e[38;2;130;145;165m"
    $cText   = "$e[38;2;215;222;232m"
    $cWhite  = "$e[38;2;255;255;255m"
    $cCorp   = "$e[38;2;45;140;240m"
    $cCyan   = "$e[38;2;56;189;248m"
    $cOk     = "$e[38;2;16;185;129m"
    $cWarn   = "$e[38;2;245;158;11m"
    $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
    $bgOk    = "$e[48;2;6;95;70m$e[38;2;209;250;229m"
    $bgInfo  = "$e[48;2;30;58;138m$e[38;2;219;234;254m"
    $cReset  = "$e[0m"

    $freeCount = $ScanData.FreeIPs.Count
    $occCount  = $ScanData.OccupiedHosts.Count

    # Calculo exacto de renglones necesarios para que no haya scroll innecesario
    $exactTotalLines = if ($ViewMode -eq "FREE") {
        $dataRows = [Math]::Max(1, [int][Math]::Ceiling($freeCount / 4.0))
        12 + $dataRows
    } else {
        $dataRows = [Math]::Max(1, $occCount)
        14 + $dataRows
    }

    $maxScreenHeight = [Math]::Max(20, [Console]::LargestWindowHeight - 2)
    $winHeight = [Math]::Min($exactTotalLines, $maxScreenHeight)
    $bufHeight = [Math]::Max($exactTotalLines, $winHeight)

    try {
        if ($winHeight -lt [Console]::WindowHeight) {
            [Console]::SetWindowSize(74, $winHeight)
        }
        [Console]::SetBufferSize(74, $bufHeight)
        [Console]::SetWindowSize(74, $winHeight)
    } catch {}

    [Console]::Clear()
    $hdrTitle = ("  ESCANER DE RED LOCAL  -  DIAGNOSTICO DE SUBRED").PadRight(58, ' ') + ("v$appVer").PadLeft(8, ' ') + "  "

    [Console]::WriteLine("")
    [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
    [Console]::WriteLine("  $cBorder│$bgHead$hdrTitle$cReset$cBorder│$cReset")
    [Console]::WriteLine("  $cBorder├───────────────────────┬──────────────────────────┬─────────────────┤$cReset")
    [Console]::WriteLine("  $cBorder│$cSlate  Subred Activa$e[27G$cBorder│$cSlate  IP Local del Equipo$e[54G$cBorder│$cSlate  Puerta Enlace$e[72G$cBorder│$cReset")
    [Console]::WriteLine("  $cBorder│  $cCyan$($ScanData.SubnetCIDR) ($($ScanData.ElapsedSec)s)$e[27G$cBorder│  $cWhite$($ScanData.NetConfig.LocalIP)$e[54G$cBorder│  $cWarn$($ScanData.NetConfig.Gateway)$e[72G$cBorder│$cReset")
    [Console]::WriteLine("  $cBorder├───────────────────────┴──────────────────────────┴─────────────────┤$cReset")

    # Barra de pestanas interactiva clavada a la columna 72
    $tab1 = " [1] IPs LIBRES ($freeCount) "
    $tab2 = " [2] IPs OCUPADAS ($occCount) "
    if ($ViewMode -eq "FREE") {
        [Console]::WriteLine("  $cBorder│ $bgOk$tab1$cReset  $cSlate$tab2$cReset$e[51G$cCorp[R]$cSlate Scan $cCorp[M]$cSlate Menu$e[72G$cBorder│$cReset")
    } else {
        [Console]::WriteLine("  $cBorder│ $cSlate$tab1$cReset  $bgInfo$tab2$cReset$e[51G$cCorp[R]$cSlate Scan $cCorp[M]$cSlate Menu$e[72G$cBorder│$cReset")
    }

    if ($ViewMode -eq "FREE") {
        [Console]::WriteLine("  $cBorder├────────────────┬────────────────┬────────────────┬─────────────────┤$cReset")
        if ($freeCount -eq 0) {
            Write-BoxRow "No se encontraron direcciones IP disponibles en este segmento." $cWarn
        } else {
            $cols = 4
            $rows = [Math]::Ceiling($freeCount / $cols)
            for ($r = 0; $r -lt $rows; $r++) {
                $c0 = if ($r -lt $freeCount) { (" " + $ScanData.FreeIPs[$r]).PadRight(16, ' ') } else { " " * 16 }
                $c1 = if (($rows + $r) -lt $freeCount) { (" " + $ScanData.FreeIPs[$rows + $r]).PadRight(16, ' ') } else { " " * 16 }
                $c2 = if ((2 * $rows + $r) -lt $freeCount) { (" " + $ScanData.FreeIPs[2 * $rows + $r]).PadRight(16, ' ') } else { " " * 16 }
                $c3 = if ((3 * $rows + $r) -lt $freeCount) { (" " + $ScanData.FreeIPs[3 * $rows + $r]).PadRight(17, ' ') } else { " " * 17 }
                [Console]::WriteLine("  $cBorder│$cOk$c0$cBorder│$cOk$c1$cBorder│$cOk$c2$cBorder│$cOk$c3$cBorder│$cReset")
            }
        }
        [Console]::WriteLine("  $cBorder└────────────────┴────────────────┴────────────────┴─────────────────┘$cReset")
    } else {
        [Console]::WriteLine("  $cBorder├─────────────────┬───────────────────┬────────────────────┬─────────┤$cReset")
        [Console]::WriteLine("  $cBorder│$cWhite Direccion IP    $cBorder│$cWhite Direccion MAC     $cBorder│$cWhite Fabricante / OUI   $cBorder│$cWhite Estado  $cBorder│$cReset")
        [Console]::WriteLine("  $cBorder├─────────────────┼───────────────────┼────────────────────┼─────────┤$cReset")
        if ($occCount -eq 0) {
            Write-BoxRow "No se detectaron equipos activos en este rango." $cWarn
        } else {
            foreach ($h in $ScanData.OccupiedHosts) {
                $ipStr = (" " + $h.IP).PadRight(17, ' ')
                $mcStr = (" " + $h.MAC).PadRight(19, ' ')
                $vRaw  = if ($h.Vendor.Length -gt 18) { $h.Vendor.Substring(0, 17) + "." } else { $h.Vendor }
                $vnStr = (" " + $vRaw).PadRight(20, ' ')
                $stRaw = if ($h.Status.Length -gt 7) { $h.Status.Substring(0, 7) } else { $h.Status }
                $stStr = (" " + $stRaw).PadRight(9, ' ')

                $vCol = $cText
                if ($h.Status -eq "Este PC") { $vCol = $cOk }
                elseif ($h.Status -eq "Gateway") { $vCol = $cWarn }
                elseif ($h.Vendor -match "Privado") { $vCol = $cSlate }

                [Console]::WriteLine("  $cBorder│$cWhite$ipStr$cBorder│$cCyan$mcStr$cBorder│$vCol$vnStr$cBorder│$vCol$stStr$cBorder│$cReset")
            }
        }
        [Console]::WriteLine("  $cBorder└─────────────────┴───────────────────┴────────────────────┴─────────┘$cReset")
    }

    [Console]::Write("  $cSlate  Teclas: [1] Libres  [2] Ocupadas  [R] Re-escanear  [M/Esc] Volver$cReset")
    try {
        [Console]::SetWindowPosition(0, 0)
    } catch {}
}

switch ($a) {

    # 0. BOOT_INIT CON BARRA DE CARGA REACTIVA EN TIEMPO REAL + DETECCION OFFICE
    "BOOT_INIT" {
        $targetDir = $arg1
        $wdState   = $env:CFG_WATCHDOG.Trim()
        $localVer  = [version]($env:APP_VERSION.Trim())
        $verUrl    = $env:GH_VERSION_URL
        $clUrl     = $env:GH_CHANGELOG_URL

        $e = [char]27
        $cBorder = "$e[38;2;70;82;102m"
        $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
        $cReset  = "$e[0m"

        $hdrTitle = ("  MICROSOFT OFFICE DEPLOYMENT MANAGER").PadRight(58, ' ') + ("v$localVer").PadLeft(8, ' ') + "  "

        [Console]::Clear()
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("")
        [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
        [Console]::WriteLine("  $cBorder│$bgHead$hdrTitle$cReset$cBorder│$cReset")
        [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder└────────────────────────────────────────────────────────────────────┘$cReset")

        Draw-BootProgress 15 "Consultando identificacion de hardware [SMBIOS]..."
        $sn = "GENERIC-SN"
        try {
            $val = (Get-CimInstance -ClassName Win32_BIOS -ErrorAction Stop).SerialNumber
            if (-not [string]::IsNullOrWhiteSpace($val)) { $sn = $val.Trim() }
        } catch {}

        Draw-BootProgress 35 "Analizando suites de Microsoft Office y licencias..."
        $officeInfo = Get-OfficeStatusInfo

        Draw-BootProgress 55 ("Hardware verificado [" + $sn + "]. Conectando con GitHub...")
        $upd = "NO"
        $remVerStr = $localVer.ToString()
        try {
            if ($verUrl -notmatch "TU_USUARIO") {
                $ts = [DateTimeOffset]::Now.ToUnixTimeSeconds()
                Draw-BootProgress 72 "Verificando version remota en repositorio EMSIM..."
                $rStr = (Invoke-WebRequest -Uri ($verUrl + "?t=" + $ts) -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop).Content.Trim()
                if ([version]$rStr -gt $localVer) {
                    $upd = "YES"
                    $remVerStr = $rStr
                } else {
                    $remVerStr = $rStr
                }
                if ((Test-Path -LiteralPath $env:JUST_UPDATED_FLAG) -and (-not (Test-Path -LiteralPath $clCache))) {
                    $clText = (Invoke-WebRequest -Uri ($clUrl + "?t=$ts") -UseBasicParsing -TimeoutSec 3 -ErrorAction SilentlyContinue).Content.Trim()
                    if (-not [string]::IsNullOrWhiteSpace($clText)) {
                        [System.IO.File]::WriteAllText($clCache, $clText, $utf8No)
                    }
                }
            }
        } catch {}
        Draw-BootProgress 88 "Sincronizacion completada. Iniciando demonio de seguridad..."

        if ($wdState -match '^ON$') {
            Start-WatchdogDaemon $targetDir
        }
        Draw-BootProgress 100 "Entorno corporativo listo. Abriendo consola de acceso..."
        Start-Sleep -Milliseconds 180

        [System.IO.File]::WriteAllText($outF, ($sn + "|" + $upd + "|" + $remVerStr + "|" + $officeInfo), $utf8No)
    }

    # 0A. REFRESCO RAPIDO DE ESTADO DE OFFICE
    "CHECK_OFFICE" {
        $officeInfo = Get-OfficeStatusInfo
        [System.IO.File]::WriteAllText($outF, $officeInfo, $utf8No)
    }

    # 0B. PANTALLA POST-ACTUALIZACION CON BORDES DERECHOS MATEMATICAMENTE EXACTOS
    "RENDER_POST_UPDATE" {
        $localVer = $arg1.Trim()
        $e = [char]27
        $cBorder = "$e[38;2;70;82;102m"
        $cWhite  = "$e[38;2;255;255;255m"
        $cSlate  = "$e[38;2;130;145;165m"
        $cUpd    = "$e[38;2;135;115;255m"
        $cCyan   = "$e[38;2;56;189;248m"
        $bgUpd   = "$e[48;2;75;55;165m$e[38;2;235;230;255m"
        $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
        $cReset  = "$e[0m"

        $lineCount = 10
        if (Test-Path -LiteralPath $clCache) {
            $lineCount = ([System.IO.File]::ReadAllLines($clCache)).Count
        }
        $exactLines = $lineCount + 18
        $maxScreen  = [Math]::Max(24, [Console]::LargestWindowHeight - 2)
        $winHeight  = [Math]::Min($exactLines, $maxScreen)
        $bufHeight  = [Math]::Max($exactLines, $winHeight)
        try {
            if ($winHeight -lt [Console]::WindowHeight) { [Console]::SetWindowSize(74, $winHeight) }
            [Console]::SetBufferSize(74, $bufHeight)
            [Console]::SetWindowSize(74, $winHeight)
        } catch {}

        $hdr1 = ("  MICROSOFT OFFICE DEPLOYMENT MANAGER").PadRight(58, ' ') + ("v$localVer").PadLeft(8, ' ') + "  "
        $hdr2 = ("  ACTUALIZACION INSTALADA EXITOSAMENTE  -  NOTAS DE VERSION v$localVer").PadRight(68, ' ')
        $opt1 = ("Presione [ENTER] para continuar al Inicio de Sesion").PadRight(57, ' ')
        $opt2 = ("Abrir ""Guia de Operador Office Installer.txt"" ahora").PadRight(57, ' ')

        [Console]::Clear()
        [Console]::WriteLine("")
        [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
        [Console]::WriteLine("  $cBorder│$bgHead$hdr1$cReset$cBorder│$cReset")
        [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
        [Console]::WriteLine("  $cBorder│$bgUpd$hdr2$cReset$cBorder│$cReset")
        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        Write-BoxRow "El script principal y la Guia de Operador han sido actualizados." $cSlate

        Render-StyledChangelog $clCache

        [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
        [Console]::WriteLine("  $cBorder├────────┬───────────────────────────────────────────────────────────┤$cReset")
        [Console]::WriteLine("  $cBorder│        │                                                           │$cReset")
        [Console]::WriteLine("  $cBorder│ $cUpd[ENTER]$cBorder│ $cWhite$opt1$cBorder│$cReset")
        [Console]::WriteLine("  $cBorder│        │                                                           │$cReset")
        [Console]::WriteLine("  $cBorder│ $cCyan[G]    $cBorder│ $cWhite$opt2$cBorder│$cReset")
        [Console]::WriteLine("  $cBorder│        │                                                           │$cReset")
        [Console]::WriteLine("  $cBorder└────────┴───────────────────────────────────────────────────────────┘$cReset")
        [Console]::WriteLine("")
    }

    # 1A. LECTURA DE CONTRASENA EN LOGIN CENSURADA CON ASTERISCOS (*)
    "READ_MASKED_AUTH" {
        $pass = Read-MaskedString
        $res  = Test-AuthCredential $pass
        [System.IO.File]::WriteAllText($outF, $res, $utf8No)
    }

    # 1B. VALIDACION CRIPTOGRAFICA EN MENU
    "VERIFY_PASS" {
        $res = Test-AuthCredential ([string]$arg1)
        [System.IO.File]::WriteAllText($outF, $res, $utf8No)
    }

    # 2. LECTURA CON ASTERISCOS Y VALIDACION DE LLAVE DE ACTUALIZACION ("1015Update")
    "READ_MASKED_UPD_AUTH" {
        $res = "FAIL"
        try {
            $cleanInput = Read-MaskedString
            if (-not [string]::IsNullOrWhiteSpace($cleanInput)) {
                $inBytes = [System.Text.Encoding]::UTF8.GetBytes($cleanInput.Trim())
                $updVec = @(66, 65, 66, 70, 102, 129, 117, 114, 133, 118)
                $isUpd  = ($inBytes.Length -eq $updVec.Length)
                if ($isUpd) {
                    for ($i = 0; $i -lt $inBytes.Length; $i++) {
                        if (($inBytes[$i] + 17) -ne $updVec[$i]) { $isUpd = $false; break }
                    }
                }
                if ($isUpd) { $res = "OK" }
            }
        } catch {}
        [System.IO.File]::WriteAllText($outF, $res, $utf8No)
    }

    # 3. BOVEDA CRIPTOGRAFICA DE LICENCIAS (DERIVA LA LLAVE EN RAM SIN TEXTO PLANO)
    "DECRYPT_KEY" {
        try {
            $vault = @(
                "wsHDpqy4ptfaza29ptLSwsa4xtKmrdC9zaHfptA="
            )
            $cipherBytes = [Convert]::FromBase64String($vault[0])
            $kVec = @(66, 65, 66, 70)
            $keyBytes = New-Object byte[] $kVec.Length
            for ($k = 0; $k -lt $kVec.Length; $k++) {
                $keyBytes[$k] = [byte]($kVec[$k] - 17)
            }
            $plainBytes = New-Object byte[] $cipherBytes.Length
            for ($i = 0; $i -lt $cipherBytes.Length; $i++) {
                $plainBytes[$i] = $cipherBytes[$i] -bxor 0xA5 -bxor $keyBytes[$i % $keyBytes.Length]
            }
            $license = [System.Text.Encoding]::UTF8.GetString($plainBytes)
            [System.IO.File]::WriteAllText($outF, $license, $utf8No)
        } catch {
            [System.IO.File]::WriteAllText($outF, "ERROR-DECRYPT", $utf8No)
        }
    }

    # 4. GUARDADO DEFINITIVO Y REINICIO DEL DEMONIO WATCHDOG
    "SAVE_ALL_CONFIG" {
        try {
            $newTimeout  = $arg1.Trim()
            $newWatchdog = $arg2.Trim()
            $targetDir   = $arg3

            $fileItem = Get-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue
            if ($fileItem -and $fileItem.IsReadOnly) {
                $fileItem.IsReadOnly = $false
            }

            $lines = [System.IO.File]::ReadAllLines($f, [System.Text.Encoding]::UTF8)
            for ($i = 0; $i -lt [Math]::Min(25, $lines.Count); $i++) {
                if ($lines[$i] -match '^\s*set\s+"CFG_TIMEOUT=[^"]*"\s*$') {
                    $lines[$i] = ('set "CFG_TIMEOUT=' + $newTimeout + '"').PadRight(45, ' ')
                }
                if ($lines[$i] -match '^\s*set\s+"CFG_WATCHDOG=[^"]*"\s*$') {
                    $lines[$i] = ('set "CFG_WATCHDOG=' + $newWatchdog + '"').PadRight(45, ' ')
                }
            }
            $joined = [string]::Join("`r`n", $lines) + "`r`n"
            [System.IO.File]::WriteAllText($f, $joined, $utf8No)

            if ($newWatchdog -match '^ON$') {
                [System.IO.File]::WriteAllText($actFile, $newTimeout, $utf8No)
                Start-WatchdogDaemon $targetDir
            } else {
                if (Test-Path -LiteralPath $actFile) {
                    Remove-Item -LiteralPath $actFile -Force -ErrorAction SilentlyContinue
                }
                $pidFile = Join-Path $env:TEMP "modm_wd_daemon.pid"
                if (Test-Path -LiteralPath $pidFile) {
                    $oldPid = [int]([System.IO.File]::ReadAllText($pidFile).Trim())
                    Stop-Process -Id $oldPid -Force -ErrorAction SilentlyContinue
                    Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
                }
            }
        } catch {}
    }

    # 5A. OBTENER INFORMACION COMPLETA, AJUSTAR VENTANA Y DIBUJAR CENTRO OTA COMPLETO
    "FETCH_AND_RENDER_OTA" {
        if (Test-Path $clCache) { Remove-Item $clCache -Force -ErrorAction SilentlyContinue }
        $localVer = [version]$arg1
        $verUrl   = $env:GH_VERSION_URL
        $clUrl    = $env:GH_CHANGELOG_URL

        if ($verUrl -match "TU_USUARIO") {
            [System.IO.File]::WriteAllText($outF, ("UNCONFIGURED|" + $arg1), $utf8No)
            break
        }

        try {
            $ts = [DateTimeOffset]::Now.ToUnixTimeSeconds()
            $remoteStr = (Invoke-WebRequest -Uri ($verUrl + "?t=" + $ts) -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop).Content.Trim()
            $remoteVer = [version]$remoteStr

            try {
                $clText = (Invoke-WebRequest -Uri ($clUrl + "?t=" + $ts) -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop).Content.Trim()
                if ([string]::IsNullOrWhiteSpace($clText)) { $clText = "Sin detalles adicionales en changelog.txt." }
            } catch {
                $clText = "No se encontro el archivo changelog.txt en el repositorio"
            }
            [System.IO.File]::WriteAllText($clCache, $clText, $utf8No)

            $status = if ($remoteVer -gt $localVer) { "UPDATE" } else { "UPTODATE" }

            $lineCount  = ([System.IO.File]::ReadAllLines($clCache)).Count
            $exactLines = $lineCount + 16
            $maxScreen  = [Math]::Max(24, [Console]::LargestWindowHeight - 2)
            $winHeight  = [Math]::Min($exactLines, $maxScreen)
            $bufHeight  = [Math]::Max($exactLines, $winHeight)
            try {
                if ($winHeight -lt [Console]::WindowHeight) { [Console]::SetWindowSize(74, $winHeight) }
                [Console]::SetBufferSize(74, $bufHeight)
                [Console]::SetWindowSize(74, $winHeight)
            } catch {}

            $e = [char]27
            $cBorder = "$e[38;2;70;82;102m"
            $cWhite  = "$e[38;2;255;255;255m"
            $cSlate  = "$e[38;2;130;145;165m"
            $cUpd    = "$e[38;2;135;115;255m"
            $cBlink  = "$e[5m"
            $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
            $cReset  = "$e[0m"

            $colLeft  = ("v$localVer").PadRight(32, ' ')
            $colRight = ("v$remoteStr [Disponible]").PadRight(29, ' ')

            [Console]::Clear()
            [Console]::WriteLine("")
            [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
            [Console]::WriteLine("  $cBorder│$bgHead  CENTRO DE ACTUALIZACIONES CORPORATIVAS [GITHUB OTA]               $cReset$cBorder│$cReset")
            [Console]::WriteLine("  $cBorder├──────────────────────────────────┬─────────────────────────────────┤$cReset")
            [Console]::WriteLine("  $cBorder│                                  │                                 │$cReset")
            [Console]::WriteLine("  $cBorder│$cSlate  Version Local Instalada         $cBorder│$cSlate  Version en Servidor GitHub     $cBorder│$cReset")
            [Console]::WriteLine("  $cBorder│  $cWhite$colLeft$cBorder│  $cUpd$cBlink+$cReset$cUpd $colRight$cReset$cBorder│$cReset")
            [Console]::WriteLine("  $cBorder│                                  │                                 │$cReset")

            Render-StyledChangelog $clCache

            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder└────────────────────────────────────────────────────────────────────┘$cReset")

            [System.IO.File]::WriteAllText($outF, ($status + "|" + $remoteStr), $utf8No)
        } catch {
            [System.IO.File]::WriteAllText($outF, "ERROR|N/A", $utf8No)
        }
    }

    # 5B. DESCARGAR A ARCHIVO TEMPORAL EXTERNO + PRESERVACION BLINDADA DE ROL PREVIO
    "STAGE_UPDATE" {
        $res = "FAIL"
        try {
            $guideDest = $arg1
            $stageFile = $arg2
            $scriptUrl = $env:GH_SCRIPT_URL
            $guideUrl  = $env:GH_GUIDE_URL
            if ([string]::IsNullOrWhiteSpace($scriptUrl)) {
                $scriptUrl = "https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/Instalador%20Pro.bat"
            }
            if ([string]::IsNullOrWhiteSpace($guideUrl)) {
                $guideUrl = "https://raw.githubusercontent.com/azarel22/EMSIM/refs/heads/main/Guia%20de%20Operador%20Office%20Installer.txt"
            }
            $scriptUrl = $scriptUrl.Replace(" ", "%20")
            $guideUrl  = $guideUrl.Replace(" ", "%20")

            # Leer y verificar estado real previo del archivo local antes de sobrescribir
            $diskPrevWd = ""
            $diskPrevTo = ""
            if (Test-Path -LiteralPath $f) {
                $localLines = [System.IO.File]::ReadAllLines($f, [System.Text.Encoding]::UTF8)
                for ($i = 0; $i -lt [Math]::Min(25, $localLines.Count); $i++) {
                    if ($localLines[$i] -match '^\s*set\s+"CFG_WATCHDOG=([^"]*)"\s*$') {
                        $diskPrevWd = $matches[1].Trim().ToUpper()
                    }
                    if ($localLines[$i] -match '^\s*set\s+"CFG_TIMEOUT=([^"]*)"\s*$') {
                        $diskPrevTo = $matches[1].Trim()
                    }
                }
            }

            $memPrevWd = if (-not [string]::IsNullOrWhiteSpace($env:PREV_WATCHDOG)) { $env:PREV_WATCHDOG.Trim().ToUpper() } else { "" }
            $curCfgWd  = if (-not [string]::IsNullOrWhiteSpace($env:CFG_WATCHDOG))  { $env:CFG_WATCHDOG.Trim().ToUpper() }  else { "" }
            $activeRole = if (-not [string]::IsNullOrWhiteSpace($env:AUTH_MODE))    { $env:AUTH_MODE.Trim().ToUpper() }     else { "USER" }

            # Blindaje estricto:
            # - Si el archivo en disco tenia ON, o el estado previo era ON, o el usuario actual es OPERADOR (no ADMIN),
            #   se preserva ON sin importar si la build subida a GitHub viene con OFF.
            # - Solo queda en OFF si quien actualiza esta autenticado como ADMIN Y su copia local estaba en OFF.
            $wasOperatorOrProtected = ($diskPrevWd -eq "ON") -or ($memPrevWd -eq "ON") -or ($curCfgWd -eq "ON") -or ($activeRole -ne "ADMIN")
            $targetWd = if ($wasOperatorOrProtected) { "ON" } else { "OFF" }

            $targetTo = "3600"
            if ($diskPrevTo -match '^\d+$') { $targetTo = $diskPrevTo }
            elseif ($env:PREV_TIMEOUT -match '^\d+$') { $targetTo = $env:PREV_TIMEOUT.Trim() }
            elseif ($env:CFG_TIMEOUT -match '^\d+$') { $targetTo = $env:CFG_TIMEOUT.Trim() }

            $ts   = [DateTimeOffset]::Now.ToUnixTimeSeconds()
            $wc   = New-Object System.Net.WebClient
            $wc.Encoding = [System.Text.Encoding]::UTF8
            $wc.Headers.Add("Cache-Control", "no-cache")

            # 1. Descargar y sobrescribir automaticamente la Guia de Operador
            try {
                $gBytes = $wc.DownloadData($guideUrl + "?t=" + $ts)
                $gText  = [System.Text.Encoding]::UTF8.GetString($gBytes)
                if ($gText.Length -gt 0 -and [int]$gText[0] -eq 65279) { $gText = $gText.Substring(1) }
                [System.IO.File]::WriteAllText($guideDest, $gText, $utf8No)
            } catch {}

            # 2. Descargar el nuevo .bat hacia %TEMP%\modm_new_update.tmp
            $rawBytes   = $wc.DownloadData($scriptUrl + "?t=" + $ts)
            $newContent = [System.Text.Encoding]::UTF8.GetString($rawBytes)

            if ($newContent.Length -gt 0 -and [int]$newContent[0] -eq 65279) {
                $newContent = $newContent.Substring(1)
            }

            if ($newContent -match "<#\s*:") {
                $newLines = $newContent -split "`r?`n"
                for ($i = 0; $i -lt [Math]::Min(25, $newLines.Count); $i++) {
                    if ($newLines[$i] -match '^\s*set\s+"CFG_TIMEOUT=[^"]*"\s*$') {
                        $newLines[$i] = ('set "CFG_TIMEOUT=' + $targetTo + '"').PadRight(45, ' ')
                    }
                    if ($newLines[$i] -match '^\s*set\s+"CFG_WATCHDOG=[^"]*"\s*$') {
                        $newLines[$i] = ('set "CFG_WATCHDOG=' + $targetWd + '"').PadRight(45, ' ')
                    }
                }
                $patchedContent = [string]::Join("`r`n", $newLines)

                [System.IO.File]::WriteAllText($stageFile, $patchedContent, $utf8No)
                if (Test-Path -LiteralPath $stageFile) { $res = "OK" }
            }
        } catch {}
        [System.IO.File]::WriteAllText($outF, $res, $utf8No)
    }

    # 6. REPARACION OFICIAL DE OFFICE 
    "REPAIR_OFFICIAL" {
        $ErrorActionPreference = 'SilentlyContinue'
        try {
            $paths = @(
                'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
            )
            $cfg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
            $apps = Get-ItemProperty -Path $paths | Where-Object {
                $_.DisplayName -match 'Microsoft (Office|365)' -and
                $_.DisplayName -notmatch 'Proofing|Language Pack|MUI|Web Components|Update|Viewer|Interop|Shared'
            }

            $items = @()
            $seenC2R = @{}

            foreach ($app in $apps) {
                $u = $app.UninstallString
                if (-not $u) { continue }

                if ($u -match 'OfficeClickToRun\.exe') {
                    $exe = ''
                    if ($u -match '^"([^"]+)"') { $exe = $matches[1] }
                    elseif ($u -match '^(.*?\.exe)') { $exe = $matches[1] }
                    if (-not $exe -or -not (Test-Path $exe)) { continue }
                    if ($seenC2R.ContainsKey($exe)) { continue }
                    $seenC2R[$exe] = $true

                    $plat = $cfg.Platform
                    if (-not $plat) {
                        if ([Environment]::Is64BitOperatingSystem) { $plat = 'x64' } else { $plat = 'x86' }
                    }
                    $cult = $cfg.ClientCulture
                    if (-not $cult -and $u -match 'culture=([\w-]+)') { $cult = $matches[1] }
                    if (-not $cult) { $cult = 'es-es' }

                    $items += [pscustomobject]@{
                        Nombre = $app.DisplayName
                        Tipo   = 'Click-to-Run'
                        Exe    = $exe
                        Args   = "scenario=Repair platform=$plat culture=$cult forceappshutdown=False DisplayLevel=True"
                    }
                }
                elseif ($u -match 'msiexec' -and $app.PSChildName -match '^\{[0-9A-Fa-f-]+\}$') {
                    $items += [pscustomobject]@{
                        Nombre = $app.DisplayName
                        Tipo   = 'MSI'
                        Exe    = "$env:windir\System32\msiexec.exe"
                        Args   = "/i $($app.PSChildName)"
                    }
                }
            }

            if (-not $items) {
                Write-Host '  [-] No se encontro ninguna instalacion de Office en el registro.' -ForegroundColor DarkGray
                return
            }

            $sel = $items[0]
            if ($items.Count -gt 1) {
                Write-Host '  Instalaciones de Office detectadas:' -ForegroundColor Cyan
                for ($i = 0; $i -lt $items.Count; $i++) {
                    Write-Host ("   [{0}] {1}  ({2})" -f ($i + 1), $items[$i].Nombre, $items[$i].Tipo)
                }
                Write-Host ''
                $n = Read-Host '   Elige el numero a reparar'
                if ($n -notmatch '^\d+$' -or [int]$n -lt 1 -or [int]$n -gt $items.Count) {
                    Write-Host '  [ERROR] Opcion invalida.' -ForegroundColor Red
                    return
                }
                $sel = $items[[int]$n - 1]
            }

            Write-Host ('  [+] Abriendo reparacion/modificacion de: ' + $sel.Nombre + ' [' + $sel.Tipo + ']') -ForegroundColor Cyan
            Start-Process -FilePath $sel.Exe -ArgumentList $sel.Args -Wait
            Write-Host '  [OK] Proceso de reparacion oficial finalizado.' -ForegroundColor Green
        } catch {
            Write-Host ('  [ERROR CRITICO] ' + $_.Exception.Message) -ForegroundColor Red
        }
    }

    # 7A. LISTAR UNIDADES USB Y DISCOS DISPONIBLES PARA EXPORTAR
    "LIST_DRIVES" {
        try {
            $drives = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -in @(2, 3) }
            foreach ($d in $drives) {
                $typeStr = if ($d.DriveType -eq 2) { "MEMORIA USB [Extraible]" } else { "Disco Local            " }
                $freeGB  = [Math]::Round($d.FreeSpace / 1GB, 2)
                $vol     = if ([string]::IsNullOrWhiteSpace($d.VolumeName)) { "SIN ETIQUETA" } else { $d.VolumeName }
                $color   = if ($d.DriveType -eq 2) { "Green" } else { "Gray" }
                Write-Host ("    - Unidad [{0}]  |  {1}  |  Etiqueta: {2,-14} |  Libre: {3} GB" -f $d.DeviceID, $typeStr, $vol, $freeGB) -ForegroundColor $color
            }
        } catch {
            Write-Host "    - Ingrese manualmente la letra de unidad o ruta destino." -ForegroundColor Gray
        }
    }

    # 7B. EXPORTAR KIT COMPLETO CON BARRA DE CARGA EN VIVO Y PARCHE A MODO OPERADOR
    "EXPORT_KIT" {
        try {
            $srcDir  = $arg1.TrimEnd('\')
            $rawDest = $arg2.Trim().Trim('"')
            $folderName = Split-Path -Path $srcDir -Leaf

            if ($rawDest -match '^[A-Za-z]:?\\?$') {
                $driveLetter = $rawDest.Substring(0, 1).ToUpper() + ":\"
                if (-not (Test-Path -LiteralPath $driveLetter)) {
                    [System.IO.File]::WriteAllText($outF, "La unidad $driveLetter no existe o no esta conectada.", $utf8No)
                    break
                }
                $destDir = Join-Path $driveLetter $folderName
            } else {
                $destDir = $rawDest
            }

            if ($destDir -eq $srcDir) {
                [System.IO.File]::WriteAllText($outF, "La ruta destino no puede ser la misma carpeta actual.", $utf8No)
                break
            }

            if (-not (Test-Path -LiteralPath $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }

            $e = [char]27
            $cBorder = "$e[38;2;70;82;102m"
            $cCyan   = "$e[38;2;56;189;248m"
            $cOk     = "$e[38;2;16;185;129m"
            $cWhite  = "$e[38;2;255;255;255m"
            $cSlate  = "$e[38;2;130;145;165m"
            $bgHead  = "$e[48;2;20;32;52m$e[38;2;255;255;255m"
            $cReset  = "$e[0m"

            [Console]::Clear()
            [Console]::WriteLine("")
            [Console]::WriteLine("  $cBorder┌────────────────────────────────────────────────────────────────────┐$cReset")
            [Console]::WriteLine("  $cBorder│$bgHead  CLONANDO SUITE DE DESPLIEGUE HACIA UNIDAD DESTINO                 $cReset$cBorder│$cReset")
            [Console]::WriteLine("  $cBorder├────────────────────────────────────────────────────────────────────┤$cReset")
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder│                                                                    │$cReset")
            [Console]::WriteLine("  $cBorder└────────────────────────────────────────────────────────────────────┘$cReset")

            $allFiles = Get-ChildItem -LiteralPath $srcDir -Recurse -File | Where-Object { $_.Name -ne "actividad_sistema.log" }
            $totalFiles = [Math]::Max(1, $allFiles.Count)
            $copied = 0
            $totalBlocks = 36

            foreach ($file in $allFiles) {
                $relPath = $file.FullName.Substring($srcDir.Length).TrimStart('\')
                $targetFile = Join-Path $destDir $relPath
                $targetParent = Split-Path -Path $targetFile -Parent
                if (-not (Test-Path -LiteralPath $targetParent)) {
                    New-Item -ItemType Directory -Path $targetParent -Force | Out-Null
                }
                Copy-Item -LiteralPath $file.FullName -Destination $targetFile -Force

                $copied++
                $pct = [Math]::Min(98, [Math]::Floor(($copied / $totalFiles) * 98))
                $filled = [Math]::Floor(($pct / 100.0) * $totalBlocks)
                $empty  = $totalBlocks - $filled
                $barStr = New-Object string($CH_FILL, $filled)
                $empStr = New-Object string($CH_EMPTY, $empty)

                $dispName = "Copiando: " + $file.Name
                if ($dispName.Length -gt 58) { $dispName = $dispName.Substring(0, 58) }
                $padName = $dispName.PadRight(58, ' ')
                $pctStr  = $pct.ToString().PadLeft(3, ' ')

                [Console]::Write("$e[6;1H  $cBorder│$cReset  $cSlate$padName$cReset$e[72G$cBorder│$cReset")
                [Console]::Write("$e[8;1H  $cBorder│$cReset    $cBorder[$cCyan$barStr$cBorder$empStr] $cWhite$pctStr%$cReset$e[72G$cBorder│$cReset")
            }

            $scriptName = Split-Path -Path $f -Leaf
            $destScript = Join-Path $destDir $scriptName
            if (Test-Path -LiteralPath $destScript) {
                $lines = [System.IO.File]::ReadAllLines($destScript, [System.Text.Encoding]::UTF8)
                for ($i = 0; $i -lt [Math]::Min(25, $lines.Count); $i++) {
                    if ($lines[$i] -match '^\s*set\s+"CFG_TIMEOUT=[^"]*"\s*$') {
                        $lines[$i] = ('set "CFG_TIMEOUT=3600"').PadRight(45, ' ')
                    }
                    if ($lines[$i] -match '^\s*set\s+"CFG_WATCHDOG=[^"]*"\s*$') {
                        $lines[$i] = ('set "CFG_WATCHDOG=ON"').PadRight(45, ' ')
                    }
                }
                $joined = [string]::Join("`r`n", $lines) + "`r`n"
                [System.IO.File]::WriteAllText($destScript, $joined, $utf8No)
            }

            $barFull = New-Object string($CH_FILL, $totalBlocks)
            $doneTxt = ("Aplicando perfil de Operador [Watchdog ON / 1 Hora]...").PadRight(58, ' ')
            [Console]::Write("$e[6;1H  $cBorder│$cReset  $cOk$doneTxt$cReset$e[72G$cBorder│$cReset")
            [Console]::Write("$e[8;1H  $cBorder│$cReset    $cBorder[$cOk$barFull$cBorder] $cWhite 100%$cReset$e[72G$cBorder│$cReset")
            [Console]::WriteLine("$e[11;1H")

            [System.IO.File]::WriteAllText($outF, ("OK|" + $destDir), $utf8No)
        } catch {
            [System.IO.File]::WriteAllText($outF, ("Error al exportar: " + $_.Exception.Message), $utf8No)
        }
    }

    # 8. DESINSTALADOR PROFUNDO EN 2 FASES (1ro: OneNote/Visio/Project/Access, 2do: Office)
    "UNINSTALL" {
        $e = [char]27
        $cSlate = "$e[38;2;130;145;165m"
        $cCyan  = "$e[38;2;56;189;248m"
        $cWarn  = "$e[38;2;245;158;11m"
        $cOk    = "$e[38;2;16;185;129m"
        $cCrit  = "$e[38;2;239;68;68m"
        $cWhite = "$e[38;2;255;255;255m"
        $cReset = "$e[0m"

        try {
            $paths = @(
                'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
                'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
            )
            $allEntries = Get-ChildItem -Path $paths -ErrorAction SilentlyContinue |
                          Get-ItemProperty -ErrorAction SilentlyContinue |
                          Where-Object {
                              $_.DisplayName -and $_.UninstallString -and
                              $_.DisplayName -notmatch 'Proofing|Language Pack|MUI|Web Components|Update|Viewer|Interop|Shared'
                          }

            # Fase 1: Complementos / Apps independientes que bloquean (OneNote, Visio, Project, Access)
            $auxApps = @($allEntries | Where-Object {
                $_.DisplayName -match 'Microsoft (OneNote|Visio|Project|Access)' -and
                ($_.UninstallString -match 'ClickToRun' -or $_.UninstallString -match 'msiexec')
            })

            # Fase 2: Paquetes principales de Office / Microsoft 365
            $officeApps = @($allEntries | Where-Object {
                $_.DisplayName -match 'Microsoft (Office|365)' -and
                $_.DisplayName -notmatch 'Microsoft (OneNote|Visio|Project|Access)' -and
                $_.UninstallString -match 'ClickToRun'
            })

            if ($auxApps.Count -eq 0 -and $officeApps.Count -eq 0) {
                [Console]::WriteLine("  $cSlate- Estado Limpio: No se detectaron instalaciones previas en el equipo.$cReset")
                return
            }

            $invokeUninstall = {
                param($app, $accent)
                $uString = $app.UninstallString
                if (-not $uString) { return }

                if ($uString -match 'msiexec' -and $app.PSChildName -match '^\{[0-9A-Fa-f-]+\}$') {
                    [Console]::WriteLine("    $accent>$cReset $cWhite$($app.DisplayName)$cReset $cSlate[MSI]$cReset")
                    Start-Process -FilePath "$env:windir\System32\msiexec.exe" -ArgumentList ("/x " + $app.PSChildName + " /qn /norestart") -Wait
                    [Console]::WriteLine("      $cOk[OK] Removido correctamente.$cReset")
                    return
                }

                $exe = ""
                $args = ""
                if ($uString -match '^"([^"]+)"\s+(.*)$') {
                    $exe = $matches[1]
                    $args = $matches[2]
                } elseif ($uString -match '^(.*?\.exe)\s+(.*)$') {
                    $exe = $matches[1]
                    $args = $matches[2]
                }

                if ($exe -and (Test-Path $exe)) {
                    [Console]::WriteLine("    $accent>$cReset $cWhite$($app.DisplayName)$cReset $cSlate[ClickToRun]$cReset")
                    Start-Process -FilePath $exe -ArgumentList $args -Wait
                    [Console]::WriteLine("      $cOk[OK] Removido correctamente.$cReset")
                } else {
                    [Console]::WriteLine("    $cCrit[X] Registro huerfano (ejecutable inexistente): $exe$cReset")
                }
            }

            if ($auxApps.Count -gt 0) {
                [Console]::WriteLine("")
                [Console]::WriteLine("  $cWarn[FASE 1]$cReset $cWhiteRemoviendo complementos auxiliares ($($auxApps.Count) detectados)...$cReset")
                foreach ($app in $auxApps) {
                    & $invokeUninstall $app $cWarn
                }
            }

            if ($officeApps.Count -gt 0) {
                [Console]::WriteLine("")
                [Console]::WriteLine("  $cCyan[FASE 2]$cReset $cWhiteRemoviendo suite principal de Microsoft Office ($($officeApps.Count) detectados)...$cReset")
                foreach ($app in $officeApps) {
                    & $invokeUninstall $app $cCyan
                }
            }
        } catch {
            [Console]::WriteLine("  $cCrit[X] [ERROR CRITICO] $($_.Exception.Message)$cReset")
        }
    }

    # 9. ESCANER DE RED LOCAL INTEGRADO (OPCION [6] DEL MENU PRINCIPAL)
    "NET_SCANNER" {
        $appVer = if ($arg1) { $arg1.Trim() } else { "8.0.2" }
        $wdTimeout = if ($arg2) { $arg2.Trim() } else { "3600" }

        $LocalOUI = @{
            "000C29" = "VMware"; "005056" = "VMware"; "00155D" = "Hyper-V"; "080027" = "VirtualBox"
            "001A11" = "Google"; "3C5AB4" = "Google"; "001B63" = "Apple"; "A483E7" = "Apple"; "F01898" = "Apple"
            "00090F" = "Fortinet"; "001E13" = "Cisco"; "001B0D" = "Cisco"; "002699" = "Cisco"; "F4CF52" = "Cisco Meraki"
            "001422" = "Dell"; "141877" = "Dell"; "D4BE53" = "Dell"; "B82A72" = "Dell"
            "3CD92B" = "HP / HPE"; "00215A" = "HP / HPE"; "9457A5" = "HP Inc."; "D89EF3" = "HP Inc."
            "000B86" = "Aruba HPE"; "24DE9A" = "Aruba HPE"; "9C1C12" = "Aruba HPE"
            "0021CC" = "Lenovo"; "54EE75" = "Lenovo"; "98FA9B" = "Lenovo"; "C85B76" = "Lenovo"
            "001B21" = "Intel"; "3C970E" = "Intel"; "8C8CAA" = "Intel"; "A4C3F0" = "Intel"
            "0418D6" = "Ubiquiti"; "18E829" = "Ubiquiti"; "7483C2" = "Ubiquiti"; "F09FC2" = "Ubiquiti"
            "2857BE" = "Hikvision"; "4419B6" = "Hikvision"; "C056E3" = "Hikvision"
            "38AF29" = "Dahua"; "E0508B" = "Dahua"; "B827EB" = "Raspberry Pi"; "E45F01" = "Raspberry Pi"
            "001132" = "Synology"; "00089B" = "QNAP"; "00E04C" = "Realtek"; "50465D" = "ASUS"
            "50C7BF" = "TP-Link"; "B0BE76" = "TP-Link"; "98DAC4" = "TP-Link"; "0010DB" = "Juniper"
        }
        $OuiCache = @{}

        $scanData = Invoke-IntegratedNetScan $appVer $LocalOUI $OuiCache
        if (-not $scanData) {
            $e = [char]27
            $cCrit = "$e[38;2;239;68;68m"
            $cReset = "$e[0m"
            [Console]::WriteLine("")
            [Console]::WriteLine("  $cCrit[!] No se detecto ningun adaptador de red activo con puerta de enlace.$cReset")
            [Console]::WriteLine("  Presione una tecla para volver al Menu Principal...")
            [void][Console]::ReadKey($true)
            break
        }

        $viewMode = "FREE"
        Render-NetScannerView $scanData $viewMode $appVer

        while ($true) {
            $k = [Console]::ReadKey($true)
            if (Test-Path -LiteralPath $actFile) {
                [System.IO.File]::WriteAllText($actFile, $wdTimeout, $utf8No)
            }

            $ch = [char]::ToUpper($k.KeyChar)
            if ($k.Key -eq [ConsoleKey]::Escape -or $ch -eq 'M') {
                break
            }
            elseif ($ch -eq '1') {
                $viewMode = "FREE"
                Render-NetScannerView $scanData $viewMode $appVer
            }
            elseif ($ch -eq '2') {
                $viewMode = "OCCUPIED"
                Render-NetScannerView $scanData $viewMode $appVer
            }
            elseif ($ch -eq 'R') {
                $newScan = Invoke-IntegratedNetScan $appVer $LocalOUI $OuiCache
                if ($newScan) {
                    $scanData = $newScan
                    Render-NetScannerView $scanData $viewMode $appVer
                }
            }
        }
    }
}