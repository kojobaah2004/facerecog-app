/**
 * Face Recognition System - Frontend Logic
 * ----------------------------------------
 * Handles:
 *  1. Checking FastAPI backend health (GET /)
 *  2. Uploading an image file to POST /predict
 *  3. Opening the browser webcam, capturing a snapshot, and sending to POST /predict
 *  4. Drawing green bounding boxes + name + confidence % on the HTML5 canvas
 *  5. Displaying results as "Name - 94% - Face 1" or "No face detected, try another image"
 */

// DOM Element References
const apiStatus = document.getElementById("apiStatus");
const statusText = document.getElementById("statusText");
const apiUrlInput = document.getElementById("apiUrlInput");
const recheckBtn = document.getElementById("recheckBtn");

const emptyState = document.getElementById("emptyState");
const webcamVideo = document.getElementById("webcamVideo");
const resultCanvas = document.getElementById("resultCanvas");
const loadingOverlay = document.getElementById("loadingOverlay");
const imageMeta = document.getElementById("imageMeta");

const imageInput = document.getElementById("imageInput");
const uploadBtn = document.getElementById("uploadBtn");
const webcamBtn = document.getElementById("webcamBtn");
const snapshotBtn = document.getElementById("snapshotBtn");
const stopWebcamBtn = document.getElementById("stopWebcamBtn");

const faceCount = document.getElementById("faceCount");
const errorBanner = document.getElementById("errorBanner");
const resultsEmpty = document.getElementById("resultsEmpty");
const resultsEmptyText = document.getElementById("resultsEmptyText");
const resultsList = document.getElementById("resultsList");

let activeStream = null;

// Automatically use the current origin when served from the unified FastAPI backend
// (e.g., https://facerecog-app.onrender.com or http://127.0.0.1:8000), while keeping
// the http://127.0.0.1:8000 default if opened via file:// or a separate static port.
if (
  window.location.protocol.startsWith("http") &&
  window.location.port !== "5500"
) {
  apiUrlInput.value = window.location.origin;
}

/** Returns the base backend URL without any trailing slash. */
function getApiBaseUrl() {
  return apiUrlInput.value.trim().replace(/\/+$/, "");
}

/** Check if the FastAPI backend is reachable at GET /health. */
async function checkBackendHealth() {
  apiStatus.classList.remove("online", "offline");
  statusText.textContent = "Checking API...";

  try {
    const response = await fetch(`${getApiBaseUrl()}/health`);
    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }
    const text = await response.text();
    apiStatus.classList.add("online");
    statusText.textContent = text.replace(/"/g, "") || "API is running";
  } catch (err) {
    apiStatus.classList.add("offline");
    statusText.textContent = "API offline";
  }
}

/** Show or hide the error alert banner. */
function showError(message) {
  if (!message) {
    errorBanner.hidden = true;
    errorBanner.textContent = "";
    return;
  }
  errorBanner.hidden = false;
  errorBanner.textContent = message;
}

/** Toggle loading overlay and disable action buttons while predicting. */
function setLoading(isLoading) {
  loadingOverlay.hidden = !isLoading;
  uploadBtn.disabled = isLoading;
  webcamBtn.disabled = isLoading;
  snapshotBtn.disabled = isLoading;
}

/** Stop active webcam stream if running. */
function stopWebcam() {
  if (activeStream) {
    activeStream.getTracks().forEach((track) => track.stop());
    activeStream = null;
  }
  webcamVideo.srcObject = null;
  webcamVideo.hidden = true;
  snapshotBtn.hidden = true;
  stopWebcamBtn.hidden = true;
  webcamBtn.hidden = false;
}

/** Start the user's webcam and display live video preview. */
async function startWebcam() {
  showError("");

  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
    showError("Webcam access is not supported in this browser or context (use http://localhost or HTTPS).");
    return;
  }

  try {
    activeStream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: "user" },
      audio: false,
    });

    webcamVideo.srcObject = activeStream;
    webcamVideo.hidden = false;
    resultCanvas.hidden = true;
    emptyState.hidden = true;

    webcamBtn.hidden = true;
    snapshotBtn.hidden = false;
    stopWebcamBtn.hidden = false;
    imageMeta.textContent = "Live Webcam";
  } catch (err) {
    showError(`Could not open webcam: ${err.message}`);
  }
}

/**
 * Draw an image (HTMLImageElement or HTMLVideoElement) onto the canvas,
 * then overlay green bounding boxes and labels for every detected face.
 */
function renderDetectionsOnCanvas(sourceElement, width, height, faces) {
  const ctx = resultCanvas.getContext("2d");

  // Match canvas internal resolution to the original image dimensions
  // so bounding box coordinates [x1, y1, x2, y2] align pixel-for-pixel.
  resultCanvas.width = width;
  resultCanvas.height = height;

  // Draw the original image or snapshot frame
  ctx.clearRect(0, 0, width, height);
  ctx.drawImage(sourceElement, 0, 0, width, height);

  // Scale box thickness and font size proportionally to image resolution
  const baseScale = Math.max(width, height) / 700;
  const lineWidth = Math.max(2, Math.round(3 * baseScale));
  const fontSize = Math.max(14, Math.round(18 * baseScale));
  const paddingX = Math.max(6, Math.round(8 * baseScale));
  const paddingY = Math.max(4, Math.round(5 * baseScale));

  ctx.font = `700 ${fontSize}px -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif`;
  ctx.textBaseline = "top";

  faces.forEach((face) => {
    const [x1, y1, x2, y2] = face.bbox;
    const confidencePct = Math.round(face.confidence * 100);
    const label = `${face.name} ${confidencePct}%`;

    // Draw green bounding box around the face
    ctx.strokeStyle = "#22c55e";
    ctx.lineWidth = lineWidth;
    ctx.strokeRect(x1, y1, x2 - x1, y2 - y1);

    // Measure label background pill
    const textMetrics = ctx.measureText(label);
    const labelWidth = textMetrics.width + paddingX * 2;
    const labelHeight = fontSize + paddingY * 2;

    // Place label above the box, or inside the top of the box if near top edge
    const labelX = Math.max(0, Math.min(x1, width - labelWidth));
    const labelY = y1 - labelHeight >= 0 ? y1 - labelHeight : Math.max(0, y1);

    // Green pill background
    ctx.fillStyle = "#22c55e";
    ctx.fillRect(labelX, labelY, labelWidth, labelHeight);

    // Crisp dark text on top of the green pill
    ctx.fillStyle = "#052e16";
    ctx.fillText(label, labelX + paddingX, labelY + paddingY);
  });

  resultCanvas.hidden = false;
  emptyState.hidden = true;
}

/** Update the right-hand Results Panel with detected faces or empty message. */
function renderResultsList(faces) {
  resultsList.innerHTML = "";
  resultsEmpty.classList.remove("no-face");

  if (!faces || faces.length === 0) {
    faceCount.textContent = "0 faces";
    faceCount.classList.remove("has-faces");
    resultsList.hidden = true;
    resultsEmpty.hidden = false;
    resultsEmpty.classList.add("no-face");
    resultsEmptyText.textContent = "No face detected, try another image";
    return;
  }

  faceCount.textContent = `${faces.length} ${faces.length === 1 ? "face" : "faces"}`;
  faceCount.classList.add("has-faces");
  resultsEmpty.hidden = true;
  resultsList.hidden = false;

  faces.forEach((face, index) => {
    const confidencePct = Math.round(face.confidence * 100);
    const li = document.createElement("li");
    li.className = "result-item";

    const title = document.createElement("div");
    title.className = "result-label";
    title.textContent = `${face.name} - ${confidencePct}% - Face ${index + 1}`;

    const bar = document.createElement("div");
    bar.className = "confidence-bar";
    const fill = document.createElement("div");
    fill.className = "confidence-fill";
    fill.style.width = `${Math.min(100, Math.max(0, confidencePct))}%`;
    bar.appendChild(fill);

    const coords = document.createElement("div");
    coords.className = "result-coords";
    coords.textContent = `Box: [${face.bbox.map((n) => Math.round(n)).join(", ")}]`;

    li.appendChild(title);
    li.appendChild(bar);
    li.appendChild(coords);
    resultsList.appendChild(li);
  });
}

/**
 * Send an image Blob/File to POST /predict and render boxes + results.
 */
async function predictImage(fileOrBlob, filename, sourceElement, width, height) {
  showError("");
  setLoading(true);

  const formData = new FormData();
  formData.append("file", fileOrBlob, filename);

  try {
    const response = await fetch(`${getApiBaseUrl()}/predict`, {
      method: "POST",
      body: formData,
    });

    if (!response.ok) {
      let errorDetail = `Server error (${response.status})`;
      try {
        const errJson = await response.json();
        if (errJson.detail) errorDetail = errJson.detail;
      } catch (_) {}
      throw new Error(errorDetail);
    }

    const data = await response.json();
    const faces = Array.isArray(data.faces) ? data.faces : [];

    renderDetectionsOnCanvas(sourceElement, width, height, faces);
    renderResultsList(faces);
  } catch (err) {
    // Still show the uploaded/captured image cleanly even if API fails
    renderDetectionsOnCanvas(sourceElement, width, height, []);
    showError(
      `Could not reach backend at ${getApiBaseUrl()}/predict. Make sure uvicorn is running. (${err.message})`
    );
  } finally {
    setLoading(false);
  }
}

/** Handle user selecting an image file via Upload Image button. */
function handleFileUpload(file) {
  if (!file) return;
  stopWebcam();

  const objectUrl = URL.createObjectURL(file);
  const img = new Image();

  img.onload = () => {
    imageMeta.textContent = `${file.name} (${img.naturalWidth}×${img.naturalHeight})`;
    predictImage(file, file.name, img, img.naturalWidth, img.naturalHeight);
    URL.revokeObjectURL(objectUrl);
  };

  img.onerror = () => {
    URL.revokeObjectURL(objectUrl);
    showError("Unable to load the selected file as an image.");
  };

  img.src = objectUrl;
}

/** Capture current frame from the webcam video and send to /predict. */
function captureWebcamSnapshot() {
  if (!activeStream || webcamVideo.videoWidth === 0) {
    showError("Webcam is not ready yet.");
    return;
  }

  const width = webcamVideo.videoWidth;
  const height = webcamVideo.videoHeight;

  // Draw the current video frame onto an offscreen canvas to freeze it as a JPEG
  const tempCanvas = document.createElement("canvas");
  tempCanvas.width = width;
  tempCanvas.height = height;
  tempCanvas.getContext("2d").drawImage(webcamVideo, 0, 0, width, height);

  tempCanvas.toBlob(
    (blob) => {
      if (!blob) {
        showError("Failed to capture snapshot from webcam.");
        return;
      }

      // Freeze webcam view on resultCanvas immediately and stop live video
      const snapshotImg = new Image();
      const snapshotUrl = URL.createObjectURL(blob);
      snapshotImg.onload = () => {
        stopWebcam();
        renderDetectionsOnCanvas(snapshotImg, width, height, []);
        imageMeta.textContent = `Webcam Snapshot (${width}×${height})`;
        predictImage(blob, "webcam_snapshot.jpg", snapshotImg, width, height);
        URL.revokeObjectURL(snapshotUrl);
      };
      snapshotImg.src = snapshotUrl;
    },
    "image/jpeg",
    0.92
  );
}

// Event Listeners
uploadBtn.addEventListener("click", () => imageInput.click());

imageInput.addEventListener("change", (event) => {
  const file = event.target.files[0];
  if (file) {
    handleFileUpload(file);
    imageInput.value = "";
  }
});

webcamBtn.addEventListener("click", startWebcam);
snapshotBtn.addEventListener("click", captureWebcamSnapshot);
stopWebcamBtn.addEventListener("click", () => {
  stopWebcam();
  if (resultCanvas.width === 0) {
    emptyState.hidden = false;
    imageMeta.textContent = "No image loaded";
  } else {
    resultCanvas.hidden = false;
  }
});

recheckBtn.addEventListener("click", checkBackendHealth);

// Check API status when the page loads
checkBackendHealth();
