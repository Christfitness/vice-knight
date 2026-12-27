@echo off
setlocal
title Vice Knight setup
cd /d "%~dp0"
if not exist "tools\setup.py" goto notunzipped
call :findpy
if defined PY goto run
echo.
echo  Python is needed once. It's free, from python.org, about 30 MB.
choice /c YN /m " Install it now"
if errorlevel 2 goto nopy
winget install --exact --id Python.Python.3.13 --source winget --scope user
call :findpy
if defined PY goto run
:nopy
echo.
echo  No Python yet. Get it from https://www.python.org/downloads/
echo  On the first page of its setup, tick "Add python.exe to PATH".
echo  Then run this file again.
goto end
:run
echo.
%PY% -X utf8 "tools\setup.py" %*
goto end
:notunzipped
echo.
echo  Unzip the whole folder first: right-click the zip, Extract All.
echo  Then run this file from the unzipped folder.
:end
echo.
pause
exit /b

:findpy
set "PY="
py -3 -c "import sys" >nul 2>nul
if not errorlevel 1 set "PY=py -3"
if defined PY exit /b
for %%V in (314 313 312 311 310) do if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe" set PY="%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe"
if defined PY exit /b
python -c "import sys" >nul 2>nul
if not errorlevel 1 set "PY=python"
exit /b
