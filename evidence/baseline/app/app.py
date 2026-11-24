"""Deliberately vulnerable local training app. NEVER expose to the Internet."""
from flask import Flask, jsonify, request

app = Flask(__name__)

# Fake marker ONLY. This has no value and does not grant access to any service.
LAB_TOKEN = "EEGR580-DEMO-ALPHA-CLASS-ONLY-123456"
# Insecure hardcoded Flask configuration for Semgrep demonstration.
app.config["SECRET_KEY"] = "NOT-REAL-SECRET-EEGR580-CLASS"


@app.get("/")
def index():
    return jsonify(message="EEGR 580 isolated vulnerable lab", lab=True)


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/echo")
def echo():
    return jsonify(echo=request.args.get("value", "sample"))


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
