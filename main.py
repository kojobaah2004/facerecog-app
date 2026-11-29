"""
FastAPI Backend for Facial Recognition System
---------------------------------------------
Serves both the web frontend (index.html, style.css, script.js) and the
YOLOv8/YOLO facial recognition API from a single server:
  - GET  /          : Serves the Face Recognition System web UI (index.html)
  - GET  /style.css : Serves the website stylesheet
  - GET  /script.js : Serves the website JavaScript
  - GET  /health    : Health check returning "API is running"
  - POST /predict   : Accepts an uploaded JPG/PNG image and returns detected faces
                      with class name (from model.names), confidence, and bbox [x1, y1, x2, y2].
"""

import os

import cv2
import numpy as np
import uvicorn
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from PIL import Image
from ultralytics import YOLO

# Initialize the FastAPI application
app = FastAPI(
    title="Face Recognition System API",
    description="Unified YOLO facial recognition web app and inference API.",
    version="1.0.0",
)

# Enable CORS for all origins so any frontend or client can call the API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load the trained YOLO model ONCE at startup using a relative path
MODEL_PATH = "best.pt"
if not os.path.exists(MODEL_PATH):
    raise FileNotFoundError(
        "Model file 'best.pt' not found in the current working directory."
    )

model = YOLO(MODEL_PATH)


def get_class_name(class_id: int) -> str:
    """
    Look up the human-readable label for a predicted class ID using model.names.
    Never hardcode class names so the API always reflects the trained weights.
    """
    names = model.names
    if isinstance(names, dict):
        return str(names.get(class_id, class_id))
    if isinstance(names, (list, tuple)) and 0 <= class_id < len(names):
        return str(names[class_id])
    return str(class_id)


NO_CACHE_HEADERS = {
    "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
    "Pragma": "no-cache",
}


@app.get("/")
def serve_index():
    """Serve the main Face Recognition System web page."""
    return FileResponse("index.html", media_type="text/html", headers=NO_CACHE_HEADERS)


@app.get("/style.css")
def serve_css():
    """Serve the stylesheet for index.html."""
    return FileResponse("style.css", media_type="text/css", headers=NO_CACHE_HEADERS)


@app.get("/script.js")
def serve_js():
    """Serve the client-side JavaScript for index.html."""
    return FileResponse("script.js", media_type="application/javascript", headers=NO_CACHE_HEADERS)


@app.get("/health")
def health_check():
    """Simple health-check endpoint to confirm the API is alive."""
    return "API is running"


@app.post("/predict")
async def predict_faces(file: UploadFile = File(...)):
    """
    Accept an uploaded image (JPG/PNG), run YOLO inference, and return detected faces.

    Response format:
    {
        "faces": [
            {
                "name": "Kwame",
                "confidence": 0.94,
                "bbox": [x1, y1, x2, y2]
            }
        ]
    }
    Returns {"faces": []} if no face is detected.
    """
    # Read uploaded file bytes into memory
    image_bytes = await file.read()
    if not image_bytes:
        raise HTTPException(status_code=400, detail="Uploaded file is empty.")

    # Decode image using OpenCV (automatically handles EXIF orientation and avoids
    # Ultralytics' Pillow wrapper triggering pi-heif auto-install on invalid bytes).
    np_buffer = np.frombuffer(image_bytes, dtype=np.uint8)
    bgr_image = cv2.imdecode(np_buffer, cv2.IMREAD_COLOR)
    if bgr_image is None:
        raise HTTPException(
            status_code=400,
            detail="Invalid image file. Please upload a valid JPG or PNG image.",
        )

    rgb_image = cv2.cvtColor(bgr_image, cv2.COLOR_BGR2RGB)
    image = Image.fromarray(rgb_image)

    # Run YOLO inference on the RGB PIL image
    results = model.predict(source=image, verbose=False)

    # Gracefully handle empty results
    if not results or results[0].boxes is None or len(results[0].boxes) == 0:
        return {"faces": []}

    faces = []
    boxes = results[0].boxes

    for box in boxes:
        class_id = int(box.cls[0].item())
        confidence = round(float(box.conf[0].item()), 4)
        x1, y1, x2, y2 = [round(float(coord), 2) for coord in box.xyxy[0].tolist()]

        faces.append(
            {
                "name": get_class_name(class_id),
                "confidence": confidence,
                "bbox": [x1, y1, x2, y2],
            }
        )

    # Sort detections from highest confidence to lowest confidence
    faces.sort(key=lambda item: item["confidence"], reverse=True)

    return {"faces": faces}


if __name__ == "__main__":
    # Read PORT from environment (Render sets $PORT automatically; defaults to 8000 locally)
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run("main:app", host="0.0.0.0", port=port)
