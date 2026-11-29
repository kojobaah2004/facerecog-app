# Lightweight Python base image compatible with PyTorch, Ultralytics, and OpenCV
FROM python:3.11-slim

# Prevent Python from writing .pyc files and bufferless stdout/stderr logs
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    YOLO_CONFIG_DIR=/tmp/Ultralytics

WORKDIR /app

# Install system libraries required by opencv-python on Debian slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Copy and install Python dependencies
# Install CPU-only PyTorch first so Render free tier avoids huge CUDA downloads
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu torch torchvision && \
    pip install --no-cache-dir -r requirements.txt

# Copy backend, frontend, and trained YOLO model (best.pt)
COPY . .

# Render injects $PORT at runtime; fallback to 8000 locally
EXPOSE 8000
CMD ["sh", "-c", "uvicorn main:app --host 0.0.0.0 --port ${PORT:-8000}"]
