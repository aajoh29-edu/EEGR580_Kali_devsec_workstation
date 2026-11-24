"""Remediated Flask app for production-style security gate validation."""
import os
from flask import Flask, jsonify, request

app = Flask(__name__)
app.config["SECRET_KEY"] = os.environ.get("FLASK_SECRET_KEY", "dev-only-override-me")


@app.get("/")
def index():
    return jsonify(message="EEGR 580 remediated app", lab=False)


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/echo")
def echo():
    return jsonify(echo=request.args.get("value", "sample"))


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
