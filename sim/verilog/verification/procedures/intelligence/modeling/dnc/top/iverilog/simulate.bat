@echo off
setlocal
cd /d "%~dp0"
call "..\..\..\..\..\..\..\..\..\settings64_iverilog.bat"
set "top=dnc_accelerator_intelligence_procedures_testbench"
set "controller="
if not defined USE_LSTM set "USE_LSTM=0"
if "%USE_LSTM%"=="1" (set "controller=-DDNC_LSTM") else if not "%USE_LSTM%"=="0" exit /b 1
iverilog -g2012 %controller% -s %top% -DDNC_DUMP -o system.vvp -c system.s || exit /b 1
vvp system.vvp > system.log || exit /b 1
type system.log
findstr /c:"PASS " system.log >nul || exit /b 1
findstr /c:"Fatal:" /c:"Failure:" /c:"ERROR:" /c:"FATAL_ERROR" /r /c:"UVM_ERROR *: *[1-9]" /c:"UVM_FATAL *: *[1-9]" system.log >nul && exit /b 1
exit /b 0
