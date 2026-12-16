from flask import Flask, jsonify

app = Flask(__name__)

VERSION = "1.0.1"

@app.route("/")
def home():
    return jsonify({
        "message": "ACS730 Final Project API",
        "version": VERSION,
        "status": "online",
        "platform": "Kubernetes"
    })

@app.route("/health")
def health():
    return jsonify({"status": "ok"})

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
