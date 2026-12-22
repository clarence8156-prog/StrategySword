@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=E:\Software\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
  for %%G in (godot.exe godot4.exe) do if not "%%~$PATH:G"=="" set "ENGINE=%%~$PATH:G"
)
if not exist "%ENGINE%" (
  echo Please open project.godot in Godot 4.8.
  pause
  exit /b 1
)
if not exist "assets\tiny_swords\free\Buildings\Blue Buildings\Castle.png" goto missing
if not exist "assets\tiny_swords\legacy_cc0\Terrain\Bridge\Bridge_All.png" goto missing
set "NEED_IMPORT="
for %%A in (enamel arcana skills) do (
  if not exist "assets\battle\%%A.png" goto missing
  if not exist ".godot\imported\%%A.png-*.ctex" set "NEED_IMPORT=1"
)
for %%T in (music1 music2) do (
  if not exist "assets\audio\%%T.mp3" goto audio_missing
  if not exist ".godot\imported\%%T.mp3-*.mp3str" set "NEED_IMPORT=1"
)
for %%S in (sword_a sword_b sword_c arrow_a arrow_b magic warning impact heal fall click victory defeat) do (
  if not exist "assets\audio\%%S.ogg" goto audio_missing
  if not exist ".godot\imported\%%S.ogg-*.oggvorbisstr" set "NEED_IMPORT=1"
)
if not exist ".godot\imported\Castle.png-*.ctex" set "NEED_IMPORT=1"
if not exist ".godot\imported\lorraine.png-*.ctex" set "NEED_IMPORT=1"
if not exist ".godot\imported\poem_of_fire.png-*.ctex" set "NEED_IMPORT=1"
if not exist "assets\units\chestnut_knight.png" goto missing
if not exist ".godot\imported\chestnut_knight.png-*.ctex" set "NEED_IMPORT=1"
for %%U in (Jeanne Lancelot Aela Pierre Marguerite Gilles Bertrand Isabelle Alain Claude Odette Philippe Captain) do (
  if not exist "assets\units\heroes\%%U_sprites.png" goto missing
  if not exist ".godot\imported\%%U_sprites.png-*.ctex" set "NEED_IMPORT=1"
)
for %%T in (chapters companions) do (
  if not exist "assets\campaign\%%T.png" goto missing
  if not exist ".godot\imported\%%T.png-*.ctex" set "NEED_IMPORT=1"
)
for %%H in (Jeanne Lancelot Aela Pierre Marguerite Gilles Bertrand) do (
  if not exist "assets\hero\avatar\%%H.png" goto missing
  if not exist "assets\hero\avatar\%%H.png.import" set "NEED_IMPORT=1"
  if not exist ".godot\imported\%%H.png-*.ctex" set "NEED_IMPORT=1"
)
if defined NEED_IMPORT (
  start "" /wait "%ENGINE%" --headless --path . --import
  if errorlevel 1 exit /b 1
)
start "" "%ENGINE%" --path .
exit /b 0
:audio_missing
echo Missing local audio files. See README.md for tools\import_audio.py.
pause
exit /b 1
:missing
echo Missing game art files. Please see README.md.
pause
exit /b 1
