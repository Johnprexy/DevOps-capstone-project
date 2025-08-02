from flask import Flask, render_template, jsonify
import os
import socket
import datetime
import psutil

app = Flask(__name__)

@app.route('/')
def home():
    return render_template('index.html')

@app.route('/health')
def health():
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.datetime.now().isoformat(),
        'hostname': socket.gethostname(),
        'version': os.environ.get('APP_VERSION', '1.0.0')
    })

@app.route('/metrics')
def metrics():
    cpu_percent = psutil.cpu_percent()
    memory = psutil.virtual_memory()
    disk = psutil.disk_usage('/')
    
    return jsonify({
        'cpu_usage_percent': cpu_percent,
        'memory_usage_percent': memory.percent,
        'memory_total_gb': round(memory.total / (1024**3), 2),
        'disk_usage_percent': round((disk.used / disk.total) * 100, 2),
        'disk_total_gb': round(disk.total / (1024**3), 2)
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)