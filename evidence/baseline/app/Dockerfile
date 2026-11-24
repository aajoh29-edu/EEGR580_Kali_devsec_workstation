# INTENTIONALLY INSECURE: for isolated, authorized educational testing only.
FROM python:3.11-slim-bookworm
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .
EXPOSE 5000
# Seeded weaknesses: no USER instruction (root) and no Docker HEALTHCHECK.
CMD ["python", "app.py"]
