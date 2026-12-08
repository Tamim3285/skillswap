@echo off
cd /d "%~dp0"
set LOG=%~dp0setup_log.txt
set "FL=flutter"
where flutter >nul 2>nul || (
  if exist "%USERPROFILE%\flutter_windows_3.50.1-stable\flutter\bin\flutter.bat" set "FL=%USERPROFILE%\flutter_windows_3.50.1-stable\flutter\bin\flutter.bat"
  if exist "%USERPROFILE%\flutter_windows_3.50.1-stable\bin\flutter.bat" set "FL=%USERPROFILE%\flutter_windows_3.50.1-stable\bin\flutter.bat"
)
echo Using: %FL% > "%LOG%"
echo ==== VERSION ==== >> "%LOG%"
call "%FL%" --version >> "%LOG%" 2>&1
if not exist android (
  echo ==== CREATE ==== >> "%LOG%"
  call "%FL%" create . --org com.skillswap --project-name skillswap --platforms=android,ios,macos,windows,web >> "%LOG%" 2>&1
)
echo ==== PUB GET ==== >> "%LOG%"
call "%FL%" pub get >> "%LOG%" 2>&1
echo ==== ANALYZE ==== >> "%LOG%"
call "%FL%" analyze >> "%LOG%" 2>&1
echo ==== TEST ==== >> "%LOG%"
call "%FL%" test >> "%LOG%" 2>&1
echo ==== EMULATORS ==== >> "%LOG%"
call "%FL%" emulators >> "%LOG%" 2>&1
echo ==== DEVICES ==== >> "%LOG%"
call "%FL%" devices >> "%LOG%" 2>&1
echo ==== DONE ==== >> "%LOG%"
