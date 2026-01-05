from fastapi import FastAPI, UploadFile, File, Form
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from transformers import BlipProcessor, BlipForConditionalGeneration
from PIL import Image
import hashlib
import datetime
import io
import os
import time
import redis


app = FastAPI(title="BLIP Image Captioning API")

# CORS for frontend communication
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # You can restrict this in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load BLIP model and processor
processor = BlipProcessor.from_pretrained("Salesforce/blip-image-captioning-base")
model = BlipForConditionalGeneration.from_pretrained("Salesforce/blip-image-captioning-base")
model.eval()

# Redis setup
redis_host = os.getenv("REDIS_HOST", "localhost")
redis_port = int(os.getenv("REDIS_PORT", 6379))
redis_client = redis.Redis(host=redis_host, port=redis_port, db=0)

# Optional cache flag
USE_CACHE = os.getenv("USE_CACHE", "true").lower() == "true"

# Helper: create a unique hash based on image and optional prompt
def get_image_hash(image_bytes: bytes, prompt: str = "") -> str:
    combined = image_bytes + prompt.encode()
    return hashlib.sha256(combined).hexdigest()

# Helper function to check if Redis is up
def check_redis():
    try:
        redis_client.ping()
        return True
    except redis.exceptions.ConnectionError:
        return False        

# Helper: compute the inference time to see how fast it goes
def compute_inference_time(start:time.time, end:time.time) -> str:
    duration_seconds = end - start
    
    # Create a timedelta object from the total seconds
    time_delta = datetime.timedelta(seconds=duration_seconds)

    # Extract components
    total_seconds = time_delta.total_seconds()

    # Calculate Hours, Minutes, and remaining Seconds (including milliseconds)
    hours = int(total_seconds // 3600)
    minutes = int((total_seconds % 3600) // 60)
    seconds = total_seconds % 60  # This will retain the fractional (millisecond) part

    # 3. Format the result string
    formatted_time = f"{hours:02d}:{minutes:02d}:{seconds:06.3f}"
    return formatted_time

# Health check endpoint
@app.get("/")
def default():
    return {"message": "BLIP captioning backend is live!"}

# Simple health check endpoint
@app.get("/health")
def health_check():
    try:
        # Check Redis connection
        redis_status = check_redis()
        
        # Get current system time for uptime check
        system_time = datetime.datetime.utcnow().strftime("%Y-%m-%d %H:%M:%S")
        
        # If Redis is down, return unhealthy response
        if not redis_status:
            return JSONResponse(
                status_code=500,
                content={
                    "status": "error",
                    "message": "Redis connection failed",
                    "system_time": system_time,
                }
            )
        
        # Everything is fine
        return JSONResponse(
            content={
                "status": "ok",
                "message": "Application is healthy",
                "redis_status": "Connected",
                "system_time": system_time,
            }
        )
    except Exception as e:
        return JSONResponse(
            status_code=500,
            content={
                "status": "error",
                "message": f"Health check failed: {str(e)}",
            }
        )


# Caption generation endpoint
@app.post("/caption")
async def generate_caption(
    image: UploadFile = File(...),
    prompt: str = Form(None)
):
    start = time.time()
    try:
        image_bytes = await image.read()
        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        cache_key = get_image_hash(image_bytes, prompt or "")

        # Use cached caption if available
        if USE_CACHE:
            cached_caption = redis_client.get(cache_key)
            if cached_caption:
                print("Cache hit!")
                end = time.time()
                inference_time = compute_inference_time(start, end)
                return JSONResponse(content={"caption": cached_caption.decode(), "inference_time": inference_time})

        # Prepare input for BLIP
        inputs = processor(images=pil_image, text=prompt if prompt else None, return_tensors="pt")
        
        # Generate caption
        output = model.generate(**inputs)
        caption = processor.tokenizer.decode(output[0], skip_special_tokens=True)

        # Cache result if enabled
        if USE_CACHE:
            redis_client.set(cache_key, caption)
        end = time.time()
        inference_time = compute_inference_time(start, end)
        return JSONResponse(content={"caption": caption, "inference_time": inference_time})

    except Exception as e:
        return JSONResponse(status_code=500, content={"error": str(e)})