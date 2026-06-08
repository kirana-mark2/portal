# ---- Build stage (Tailwind) ----
FROM node:22-alpine AS tailwind-builder
WORKDIR /frontend
COPY frontend/ ./
RUN npm install -D tailwindcss@3 && \
    ./node_modules/.bin/tailwindcss -i ./src/input.css -o ./static/tailwind.css --minify

# ---- Runtime stage ----
FROM python:3.11-slim
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
RUN apt-get update && apt-get install -y \
    build-essential \
    libsqlite3-dev \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app/ ./app/
COPY --from=tailwind-builder /frontend/static/tailwind.css ./app/static/tailwind.css
COPY frontend/*.html ./app/static/
RUN mkdir -p /app/app/static/uploads && chmod -R 755 /app/app/static/uploads
EXPOSE 10010
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "10010"]
