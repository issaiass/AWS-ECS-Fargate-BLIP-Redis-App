from transformers import BlipProcessor, BlipForConditionalGeneration
from fastapi import File, UploadFile, Form
from fastapi.responses import JSONResponse
from fastapi import FastAPI
from PIL import Image
import datetime
import hashlib
import torch
import redis
import time
import io


processor = BlipProcessor.from_pretrained("Salesforce/blip-image-captioning-base")
model = BlipForConditionalGeneration.from_pretrained("Salesforce/blip-image-captioning-base")
model.eval()

redis_client = redis.Redis(host="localhost", port=6379, db=0)

app = FastAPI()

@app.get("/")
def read_root():
    return {"message": "BLIP captioning backend is live!"}

@app.post("/test-caption")
def caption_placeholder():
    return {"caption": "This is a placeholder. Real captioning coming soon!"}

@app.post("/caption")
async def generate_caption(
    image: UploadFile = File(...),
    prompt: str = Form(None) # Optional form field
):
    start = time.time()
    try:
        # Read image bytes and convert to PIL
        image_bytes = await image.read()
        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")

        # Create cache key based on image hash and prompt
        image_hash = get_image_hash(image_bytes=image_bytes)
        cache_key = f"caption:{image_hash}:prompt:{prompt or 'default'}"

        # Try redis cache
        cached_caption = redis_client.get(cache_key)

        if cached_caption:
            end = time.time()
            inference_time = compute_inference_time(start, end)
            return JSONResponse(content={"caption": cached_caption.decode("utf-8"), "inference_time": inference_time})

        # Non in cache, run inference
        if prompt:
            inputs = processor(images=pil_image, text=prompt, return_tensors="pt")
        else:
            inputs = processor(images=pil_image, return_tensors="pt")

        # Generate caption
        output = model.generate(**inputs)
        caption = processor.decode(output[0], skip_special_tokens=True)

        # Store in redis
        redis_client.set(cache_key, caption)

        end = time.time()
        inference_time = compute_inference_time(start, end)
        return JSONResponse(content={"caption": caption, "inference_time": inference_time})

    except Exception as e:
        return JSONResponse(status_code=500, content={"error": str(e)})


def get_image_hash(image_bytes:bytes) -> str:
    return hashlib.sha256(image_bytes).hexdigest()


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