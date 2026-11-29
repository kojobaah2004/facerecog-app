# How to Run & Test the Face Recognition System

## Prerequisites
1. Python 3.10+ installed.
2. Trained YOLO weights file `best.pt` placed in the project root folder (next to `main.py`).
3. Install dependencies once:
   ```bash
   pip install -r requirements.txt
   ```

## Option 1: One-Click Backup Launcher (Windows)
Double-click `start-app.bat` in the project folder. It starts the unified FastAPI server and opens `http://127.0.0.1:8000` in your browser.

## Option 2: Start Manually from Terminal (Single Server)
Open a terminal in the project root folder and run:
```bash
python -m uvicorn main:app --reload
```
Then open your browser to:
- **Website:** http://127.0.0.1:8000
- **Health Check:** http://127.0.0.1:8000/health (returns `"API is running"`)
- **Swagger API Docs:** http://127.0.0.1:8000/docs

## Test `POST /predict` via Terminal
```bash
curl -X POST "http://127.0.0.1:8000/predict" -F "file=@sample.jpg"
```
Expected JSON output:
```json
{
  "faces": [
    {
      "name": "KOJO",
      "confidence": 0.94,
      "bbox": [120.5, 45.2, 310.8, 280.1]
    }
  ]
}
```
If no face is detected, it returns `{"faces": []}`.
