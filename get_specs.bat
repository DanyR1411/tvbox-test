@echo off
set ADB=C:\Users\Dany\AppData\Local\Android\Sdk\platform-tools\adb.exe
set DEV=192.168.0.105:5555

%ADB% kill-server
timeout /t 1 /nobreak >nul
%ADB% start-server
%ADB% connect %DEV%
timeout /t 2 /nobreak >nul

echo --- SISTEMA ---
%ADB% -s %DEV% shell getprop ro.product.brand
%ADB% -s %DEV% shell getprop ro.product.manufacturer
%ADB% -s %DEV% shell getprop ro.product.model
%ADB% -s %DEV% shell getprop ro.product.name
%ADB% -s %DEV% shell getprop ro.build.version.release
%ADB% -s %DEV% shell getprop ro.build.version.sdk
%ADB% -s %DEV% shell getprop ro.build.display.id
%ADB% -s %DEV% shell getprop ro.build.date

echo --- CPU ---
%ADB% -s %DEV% shell cat /proc/cpuinfo
%ADB% -s %DEV% shell getprop ro.product.cpu.abi
%ADB% -s %DEV% shell getprop ro.product.cpu.abilist

echo --- RAM ---
%ADB% -s %DEV% shell cat /proc/meminfo

echo --- ALMACENAMIENTO ---
%ADB% -s %DEV% shell df -h

echo --- GPU ---
%ADB% -s %DEV% shell getprop ro.hardware.egl
%ADB% -s %DEV% shell getprop ro.opengles.version

echo --- PANTALLA ---
%ADB% -s %DEV% shell getprop ro.sf.lcd_density
%ADB% -s %DEV% shell wm size
%ADB% -s %DEV% shell wm density

echo --- RED ---
%ADB% -s %DEV% shell ip addr

echo --- KERNEL ---
%ADB% -s %DEV% shell uname -a

echo --- GETPROP COMPLETO ---
%ADB% -s %DEV% shell getprop

echo --- APPS SISTEMA ---
%ADB% -s %DEV% shell pm list packages -s

echo --- APPS USUARIO ---
%ADB% -s %DEV% shell pm list packages -3
