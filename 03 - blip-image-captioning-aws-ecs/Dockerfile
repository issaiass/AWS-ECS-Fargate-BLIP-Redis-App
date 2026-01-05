# Use a slim Python base image
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y git && rm -rf /var/lib/apt/lists/*

# Install Python packages
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Pre-download BLIP model + processor from Hugging Face
RUN python -c 'import torch; \
import torchvision; \
from transformers import BlipProcessor, BlipForConditionalGeneration; \
BlipForConditionalGeneration.from_pretrained("Salesforce/blip-image-captioning-base"); \
BlipProcessor.from_pretrained("Salesforce/blip-image-captioning-base")'

# Copy app code
COPY main.py .

# Expose FastAPI port
EXPOSE 8000

# Run the FastAPI app
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]