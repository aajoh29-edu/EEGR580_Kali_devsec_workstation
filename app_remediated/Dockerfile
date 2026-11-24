FROM python:3.12.8-slim-bookworm@sha256:ce725e58f173f817df660413869fc59fe9e170d8567f97bed2fbc7cf1be71308 AS builder

WORKDIR /build
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:${PATH}"
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

FROM python:3.12.8-slim-bookworm@sha256:ce725e58f173f817df660413869fc59fe9e170d8567f97bed2fbc7cf1be71308

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:${PATH}"

WORKDIR /app
RUN addgroup --system appgroup && adduser --system --ingroup appgroup appuser
COPY --from=builder /opt/venv /opt/venv
COPY app.py /app/app.py

USER appuser
EXPOSE 5000
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD python -c "import urllib.request,sys; urllib.request.urlopen('http://127.0.0.1:5000/health', timeout=3); sys.exit(0)"
CMD ["python", "app.py"]
