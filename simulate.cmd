@echo off
cd /d "%~dp0"
if not exist build mkdir build
cd build
call xvlog -sv ../rtl/game.v ../rtl/top.v ../sim/tb.sv || exit /b 1
call xelab tb -s game_test || exit /b 1
call xsim game_test -runall || exit /b 1
findstr /C:"PASS " xsim.log || exit /b 1
