@echo off
cd /d %~dp0
echo ========================================================
echo   Starting Sopaan AI ^& Career ML Backend + Admin Panel
echo   Python 3.12 Virtual Environment
echo ========================================================
venv\Scripts\python.exe -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
pause
