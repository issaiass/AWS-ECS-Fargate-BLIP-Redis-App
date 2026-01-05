# BLIP-Redis: AI-Powered Image Captioning with Caching

<p align="center">
<img src="docs/architecture/diagram.png?raw=true" alt="BLIP-Redis Architecture" width="85%"/>
</p>

An intelligent image captioning application using the Salesforce BLIP model with Redis caching, deployed on AWS ECS/Fargate. This project demonstrates production-ready AI inference with performance optimization through intelligent caching.


## Key Components

### 1. **Client Layer**
- **User Browser**: Accesses the frontend via HTTP/HTTPS
- Uses FormData API to send multipart image uploads
- Receives JSON responses with captions and inference time

### 2. **Networking Layer**

#### Internet Gateway (IGW)
- Routes inbound traffic from users to the VPC
- Enables outbound communication from ECS tasks

#### Application Load Balancer (ALB)
- **Ports**: 80 (HTTP) and 443 (HTTPS)
- **Purpose**: Distribute incoming requests across multiple ECS tasks
- **Health Checks**: Monitors ECS tasks on `/health` endpoint
- **Port Mapping**: Maps port 80/443 → 8000 (ECS task port)

**Security Group for ALB:**
- Ingress: TCP 80, 443 from 0.0.0.0/0
- Egress: All traffic to ECS Security Group

### 3. **Compute Layer: ECS Fargate**

#### ECS Cluster
- **Container Orchestration**: AWS Fargate (serverless containers)
- **Auto-scaling**: Can scale from 1 to N tasks based on load

#### ECS Tasks (Fargate)
- **Count**: Configurable (typically 2-4 for high availability)
- **CPU**: 2048 (2 vCPU)
- **Memory**: 3072 MB (3 GB)
- **Image**: Docker image from ECR (Elastic Container Registry)

**Each Task Contains:**
- Python 3.11 slim base image
- FastAPI application (main.py)
- Salesforce BLIP model (pre-downloaded ~3.5GB)
- Required dependencies:
  - transformers (HuggingFace)
  - torch & torchvision (CPU)
  - pillow (image processing)
  - redis (cache client)
  - uvicorn (ASGI server)

**Environment Variables (ECS Task Definition):**
```json
{
  "environment": [
    { "name": "REDIS_HOST", "value": "redis-endpoint.xxxxx.ng.0001.use1.cache.amazonaws.com" },
    { "name": "REDIS_PORT", "value": "6379" },
    { "name": "USE_CACHE", "value": "true" }
  ]
}
```

**Port Mapping:**
- Container Port: 8000
- Host Port: Dynamic (ALB handles routing)
- Protocol: TCP

**Security Group for ECS:**
- Ingress: TCP 8000 from ALB Security Group
- Egress: TCP 6379 to Redis Security Group, TCP 443 to internet (model downloads)

### 4. **Caching Layer: Redis**

#### Cache Strategy
```
Request Flow:
1. Image received at backend
2. Compute cache key: SHA256(image_bytes + prompt)
3. Query Redis for cache key
4. Cache Hit → Return cached caption + 10-50ms latency
5. Cache Miss → Run BLIP model inference → Store in Redis → Return caption + 500ms-2s latency
6. Subsequent identical requests → Served from cache
```

**Cache Key Example:**
```
Key: 2c26b46911185131006505bd0fd3898e6716de308ab505c785c17a942d7051b1
Value: {
    "caption": "a group of people standing in a circle",
    "timestamp": "2026-01-04T12:00:00Z"
}
```

**Security Group for Redis:**
- Ingress: TCP 6379 from ECS Security Group only
- No public internet access

### 6. **Frontend Layer**
- A local Front End Layer is used but you can deploy it on CloudFront or in an EC2 Instance too.

**Frontend URL Hardcoding Note:**
Current setup in `UploadForm.tsx` has an AWS load balancer URL:

For production, use environment variables:
```typescript
const API_ENDPOINT = process.env.NEXT_PUBLIC_API_ENDPOINT || 'https://api.yourdomain.com';
const res = await fetch(`${API_ENDPOINT}/caption`, {
```


**Key Features:**
- Advanced image captioning using Salesforce BLIP model
- Redis-based result caching for performance
- Modern React/Next.js frontend with Tailwind CSS
- AWS ECS/Fargate production deployment
- Load testing with Locust
- Docker containerization

<details open>

<summary> <b>Quick Overview</b></summary>

This project provides a complete end-to-end image captioning system:

- **Backend** (`03 - blip-image-captioning-aws-ecs/`): FastAPI application running Salesforce BLIP model with Redis caching
  - Configurable conditional captioning with text prompts
  - Health monitoring with Redis connectivity checks
  - Inference time tracking
  - CORS enabled for frontend communication

- **Frontend** (`04 - blip-ecs-frontend/`): Next.js 13 application with real-time caption generation
  - Drag-and-drop image upload
  - Optional prompt input for conditional captioning
  - Live caption preview with inference metrics
  - Dark mode UI with Tailwind CSS

- **Infrastructure**: AWS ECS/Fargate deployment with load balancing and containerized Redis

**Architecture Highlights:**
- Images are cached using SHA256(image_bytes + prompt) as the key
- Cache hits return results instantly; misses trigger model inference
- Inference time captured in HH:MM:SS.mmm format
- Model pre-downloaded during Docker build for faster startup

</details>

<details open>
<summary> <b>Project Structure</b></summary>

```
blip-redis/
├── 03 - blip-image-captioning-aws-ecs/         Production Backend
│   ├── main.py                                 FastAPI application
│   ├── requirements.txt                        Python dependencies (PyTorch, FastAPI, Redis)
│   ├── Dockerfile                              Container image definition
│   ├── locustfile.py                           Load testing configuration
│   ├── blip-ecs-task-revision3.json            AWS ECS task definition
│   ├── build_image_locally.sh                  Build Docker image
│   ├── push_ecr.sh                             Push to AWS ECR
│   ├── test_and_run_container.sh               Test Docker image
│   ├── stop_and_remove_containers.sh           Cleanup containers
│   └── install_and_run_locust.sh               Run load tests
│
├── 04 - blip-ecs-frontend/                     Production Frontend (Next.js)
│   ├── app/
│   │   ├── page.tsx                            Home page (hero + form container)
│   │   ├── layout.tsx                          Root layout with metadata
│   │   ├── globals.css                         Global styles + Tailwind
│   │   └── components/
│   │       └── UploadForm.tsx                  Main upload form (client component)
│   ├── package.json                            NPM dependencies
│   ├── tsconfig.json                           TypeScript config
│   ├── tailwind.config.js                      Tailwind CSS config
│   └── next.config.mjs                         Next.js config
│
├── 01 - BLIP Tests/                            Google Colab notebook for model testing
├── 02 - Backend Tests/                         Local backend testing scripts (earlier iteration)
├── docs/                                       AWS deployment guides
└── CLAUDE.md                                   Developer guidance (environment setup, architecture)
```

</details>

<details open>
<summary> <b>Getting Started</b></summary>

### Prerequisites
- Node.js 16+ (for frontend)
- Python 3.11 (for backend)
- Docker & Docker Compose
- 4GB+ free disk space (for BLIP model)

### Installation & Setup

**1. Clone the repository**
```bash
git clone https://github.com/yourusername/blip-redis.git
cd blip-redis
```

**2. Frontend Setup**
```bash
cd "04 - blip-ecs-frontend"
npm install
npm run dev              # Runs on http://localhost:3000
```

**3. Backend Setup (Separate Terminal)**
```bash
conda create -n blip-redis python=3.11
conda activate blip-redis
cd "03 - blip-image-captioning-aws-ecs"
pip install -r requirements.txt
```

**4. Start Redis (Separate Terminal)**
```bash
docker run -d --name redis-blip -p 6379:6379 redis
docker exec -it redis-blip redis-cli ping  # Should return: PONG
```

**5. Start Backend (Separate Terminal)**
```bash
cd "03 - blip-image-captioning-aws-ecs"
uvicorn main:app --reload  # Runs on http://localhost:8000
```

**6. Access the Application**
- Frontend: http://localhost:3000
- Backend API: http://localhost:8000
- API Docs: http://localhost:8000/docs

### ⚠️ Important: Update Frontend URL for Local Development
Edit `04 - blip-ecs-frontend/app/components/UploadForm.tsx` line 38:
```typescript
// Change this:
const res = await fetch('http://blip-load-balancer-2126866420.us-east-1.elb.amazonaws.com/caption', {

// To this:
const res = await fetch('http://localhost:8000/caption', {
```

</details>

<details open>
<summary> <b>API Reference</b></summary>

### GET `/`
Health check endpoint.
```bash
curl http://localhost:8000/
```
**Response:**
```json
{"message": "BLIP captioning backend is live!"}
```

### GET `/health`
Comprehensive health check including Redis status.
```bash
curl http://localhost:8000/health
```
**Response:**
```json
{
  "status": "ok",
  "message": "Application is healthy",
  "redis_status": "Connected",
  "system_time": "2026-01-04 12:00:00"
}
```

### POST `/caption`
Generate a caption for an uploaded image.

**Request:**
```bash
# Unconditional caption
curl -X POST http://localhost:8000/caption \
  -F "image=@your_image.jpg"

# Conditional caption (with prompt)
curl -X POST http://localhost:8000/caption \
  -F "image=@your_image.jpg" \
  -F "prompt=A professional photo of"
```

**Response:**
```json
{
  "caption": "a group of people standing in a circle",
  "inference_time": "00:00:00.516"
}
```

</details>

<details open>
<summary> <b>Configuration</b></summary>

### Backend Environment Variables
```bash
# Redis configuration
REDIS_HOST=localhost          # Default: localhost
REDIS_PORT=6379             # Default: 6379

# Feature flags
USE_CACHE=true              # Default: true - Enable/disable result caching
```

### Docker Environment
```bash
# For running container with Redis on host machine (Windows)
docker run -p 8000:8000 -e REDIS_HOST=host.docker.internal blip-backend

# For running container with Redis container (Linux/Mac)
docker run -p 8000:8000 -e REDIS_HOST=redis-blip blip-backend
```

</details>

<details open>
<summary> <b>Docker Deployment</b></summary>

### Build Docker Image
```bash
cd "03 - blip-image-captioning-aws-ecs"
bash build_image_locally.sh blip-backend latest
```

### Test Docker Image Locally
```bash
# Start Redis container first
docker run -d --name redis-blip -p 6379:6379 redis

# Run BLIP backend
docker run -p 8000:8000 -e REDIS_HOST=host.docker.internal blip-backend

# Test the endpoint
curl -X POST http://localhost:8000/caption -F "image=@sample.jpg"
```

### AWS ECR Deployment
```bash
cd "03 - blip-image-captioning-aws-ecs"
bash push_ecr.sh          # Pushes to AWS ECR

# Update ECS task definition and redeploy
# See docs/ for detailed AWS setup instructions
```

### Cleanup
```bash
bash stop_and_remove_containers.sh
```

</details>

<details open>
<summary> <b>Performance Testing</b></summary>

### Load Testing with Locust
```bash
cd "03 - blip-image-captioning-aws-ecs"
bash install_and_run_locust.sh

# Or manually:
locust -f locustfile.py --host=http://localhost:8000
```

Then open http://localhost:8089 to configure and run load tests.

### Expected Performance
- **Cache Hit**: ~10-50ms (instant Redis lookup)
- **Cache Miss**: ~500ms-2s (first inference on CPU)
- **Subsequent Requests**: Served from Redis (sub-100ms)

> Note: Model is CPU-intensive. GPU deployment will significantly improve throughput.

</details>

<details open>
<summary> <b>Troubleshooting</b></summary>

### Issue: Port Already in Use (Windows)
```bash
netstat -ano | findstr :8000
taskkill /F /PID <PID>
```

### Issue: Redis Connection Error
```
[ERROR] Redis connection failed
```
**Solutions:**
- Verify Redis is running: `docker ps` should show redis-blip container
- Check REDIS_HOST environment variable matches your setup
- For Docker on Windows, use `REDIS_HOST=host.docker.internal`
- For Docker containers on Linux/Mac, use `REDIS_HOST=redis-blip`

### Issue: Model Download Fails
```
[ERROR] Failed to download BLIP model
```
**Solutions:**
- BLIP model is ~3.5GB - ensure adequate disk space and internet bandwidth
- Model downloads on first backend startup (local) or during Docker build
- Subsequent runs use cached model from disk
- Check HuggingFace connectivity: https://huggingface.co/

### Issue: CORS Errors
**Solution:** Backend CORS is set to allow all origins. For production, restrict in `main.py`:
```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://yourdomain.com"],  # Restrict to your domain
)
```

</details>

<details open>
<summary> <b>Implementation Details</b></summary>

### Caching Strategy
- Cache key: `SHA256(image_bytes + prompt)`
- If `USE_CACHE=true` and key exists in Redis → instant return
- Cache miss → runs BLIP model inference
- Subsequent identical requests served from cache

### Image Processing
1. Image uploaded as FormData (multipart/form-data)
2. Converted to PIL Image and RGB mode
3. Processed by BLIP processor for model input
4. Model generates caption tokens
5. Tokens decoded to text using tokenizer

### Inference Time Tracking
Captured using `time.time()` before and after model generation, formatted as HH:MM:SS.mmm with millisecond precision.

### Model Architecture
- **Model**: `Salesforce/blip-image-captioning-base` (HuggingFace)
- **Processor**: BlipProcessor (handles image and text preprocessing)
- **Mode**: Inference only (eval mode, no gradient computation)
- **Input Modes**:
  - Unconditional: Image only → generic caption
  - Conditional: Image + prompt → caption influenced by prompt

</details>

<details open>
<summary> <b>Development Workflow</b></summary>

### Making Changes to Backend
```bash
# Edit main.py
nano "03 - blip-image-captioning-aws-ecs/main.py"

# Backend auto-reloads with uvicorn --reload
# No need to restart
```

### Making Changes to Frontend
```bash
# Edit React components
nano "04 - blip-ecs-frontend/app/components/UploadForm.tsx"

# Next.js hot reload applies changes instantly
# Browser auto-refreshes
```

### Building for Production
```bash
# Frontend
cd "04 - blip-ecs-frontend"
npm run build
npm start

# Backend (Docker)
cd "03 - blip-image-captioning-aws-ecs"
bash build_image_locally.sh blip-backend prod
```

</details>

<details open>
<summary> <b>Future Enhancements</b></summary>

- [ ] GPU support for faster inference (CUDA/Metal)
- [ ] Batch image processing endpoint
- [ ] Result history/export functionality
- [ ] Multiple BLIP model variants (base, large, etc.)
- [ ] Autonomous navigation integration
- [ ] Image preprocessing (resize, denoise, enhance)
- [ ] Multi-language caption support
- [ ] Web-based model management dashboard

</details>

<details open>
<summary> <b>Contributing</b></summary>

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

**Development Guidelines:**
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

</details>

<details open>
<summary> :iphone: <b>Having Problems?<b></summary>

<p align = "center">

[<img src="https://img.shields.io/badge/linkedin-%230077B5.svg?&style=for-the-badge&logo=linkedin&logoColor=white" />](https://www.linkedin.com/in/riawa)
[<img src="https://img.shields.io/badge/telegram-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white"/>](https://t.me/issaiass)
[<img src="https://img.shields.io/badge/instagram-%23E4405F.svg?&style=for-the-badge&logo=instagram&logoColor=white">](https://www.instagram.com/daqsyspty/)
[<img src="https://img.shields.io/badge/twitter-%231DA1F2.svg?&style=for-the-badge&logo=twitter&logoColor=white" />](https://twitter.com/daqsyspty) 
[<img src ="https://img.shields.io/badge/facebook-%233b5998.svg?&style=for-the-badge&logo=facebook&logoColor=white%22">](https://www.facebook.com/daqsyspty)
[<img src="https://img.shields.io/badge/linkedin-%230077B5.svg?&style=for-the-badge&logo=linkedin&logoColor=white" />](https://www.linkedin.com/in/riawe)
[<img src="https://img.shields.io/badge/tiktok-%23000000.svg?&style=for-the-badge&logo=tiktok&logoColor=white" />](https://www.linkedin.com/in/riawe)
[<img src="https://img.shields.io/badge/whatsapp-%23075e54.svg?&style=for-the-badge&logo=whatsapp&logoColor=white" />](https://wa.me/50766168542?text=Hello%20Rangel)
[<img src="https://img.shields.io/badge/hotmail-%23ffbb00.svg?&style=for-the-badge&logo=hotmail&logoColor=white" />](mailto:issaiass@hotmail.com)
[<img src="https://img.shields.io/badge/gmail-%23D14836.svg?&style=for-the-badge&logo=gmail&logoColor=white" />](mailto:riawalles@gmail.com)

</p

</details>

<details open>
<summary> <b>License<b></summary>
<p align = "center">
<img src= "https://mirrors.creativecommons.org/presskit/buttons/88x31/svg/by-sa.svg" />
</p>
</details>
