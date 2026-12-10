FROM python:3.11-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 OMP_NUM_THREADS=2 TORCH_THREADS=2
RUN apt-get update && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 && rm -rf /var/lib/apt/lists/*
WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
COPY advice ./advice
COPY models ./models
COPY rag_index ./rag_index
# bake the embedding model into the image (no download at start-up)
RUN python -c "from sentence_transformers import SentenceTransformer; SentenceTransformer('BAAI/bge-small-en-v1.5')"
# Cloud Run sets $PORT (8080); Hugging Face Spaces expects 7860
ENV PORT=8080
CMD uvicorn app.main:app --host 0.0.0.0 --port ${PORT} --workers 1
