@echo off
cd /d "%~dp0"
if not exist .venv (
  python -m venv .venv
  call .venv\Scripts\activate.bat
  pip install -r requirements.txt
) else (
  call .venv\Scripts\activate.bat
  pip install -r requirements.txt -q
)
uvicorn app.main:app --host 0.0.0.0 --port 5984 --reload
