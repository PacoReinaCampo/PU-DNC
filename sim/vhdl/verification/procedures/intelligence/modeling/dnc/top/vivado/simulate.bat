@echo off
setlocal
cd /d "%~dp0"
call "..\..\..\..\..\..\..\..\..\settings64_vivado.bat"
set "top=dnc_accelerator_intelligence_procedures_testbench"
set "controller="
if not defined USE_LSTM set "USE_LSTM=0"
if "%USE_LSTM%"=="1" (set "controller=-generic_top USE_LSTM=true") else if not "%USE_LSTM%"=="0" exit /b 1
call xvhdl -prj system.prj || exit /b 1
call xelab --timescale 1ns/1ps -s system %controller% work.%top% || exit /b 1
call xsim system -runall -log system.log || exit /b 1
findstr /c:"PASS " system.log >nul || exit /b 1
findstr /c:"Fatal:" /c:"Failure:" /c:"ERROR:" /c:"FATAL_ERROR" /r /c:"UVM_ERROR *: *[1-9]" /c:"UVM_FATAL *: *[1-9]" system.log >nul && exit /b 1
exit /b 0
