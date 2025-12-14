"""
Ditto TalkingHead - Unified Service Entry Point
Supports UI, API, and MCP interfaces
"""

import os
import sys
import logging
import uuid
import time
from pathlib import Path
from typing import Optional, Dict
from flask import Flask, request, jsonify, send_file, render_template_string
from flask_cors import CORS
from flasgger import Swagger, swag_from
from werkzeug.utils import secure_filename
import traceback

# Add project root to path
sys.path.insert(0, str(Path(__file__).parent))

from gpu_manager import gpu_manager, get_gpu_info
from stream_pipeline_offline import StreamSDK
from inference import run as run_inference

# Configure logging
logging.basicConfig(
    level=os.getenv('LOG_LEVEL', 'INFO'),
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Flask app
app = Flask(__name__)
app.config['MAX_CONTENT_LENGTH'] = 500 * 1024 * 1024  # 500MB max file size
CORS(app)

# Swagger configuration
swagger_config = {
    "headers": [],
    "specs": [
        {
            "endpoint": 'apispec',
            "route": '/apispec.json',
            "rule_filter": lambda rule: True,
            "model_filter": lambda tag: True,
        }
    ],
    "static_url_path": "/flasgger_static",
    "swagger_ui": True,
    "specs_route": "/docs"
}

swagger_template = {
    "info": {
        "title": "Ditto TalkingHead API",
        "description": "Real-time Talking Head Synthesis API - Generate speaking avatars from audio and images",
        "version": "1.0.0",
        "contact": {
            "name": "Ditto TalkingHead",
            "url": "https://github.com/antgroup/ditto-talkinghead"
        }
    },
    "tags": [
        {
            "name": "Health",
            "description": "Health check endpoints"
        },
        {
            "name": "Generation",
            "description": "Video generation endpoints"
        },
        {
            "name": "GPU",
            "description": "GPU management endpoints"
        },
        {
            "name": "Status",
            "description": "Task status endpoints"
        }
    ]
}

if os.getenv('ENABLE_SWAGGER', 'true').lower() == 'true':
    swagger = Swagger(app, config=swagger_config, template=swagger_template)

# Configuration
UPLOAD_FOLDER = Path('./uploads')
OUTPUT_FOLDER = Path('./outputs')
UPLOAD_FOLDER.mkdir(exist_ok=True)
OUTPUT_FOLDER.mkdir(exist_ok=True)

ALLOWED_AUDIO_EXTENSIONS = {'wav', 'mp3', 'flac', 'ogg', 'm4a'}
ALLOWED_IMAGE_EXTENSIONS = {'png', 'jpg', 'jpeg', 'webp'}

# Task tracking
tasks = {}

# Model configuration
DATA_ROOT = os.getenv('DATA_ROOT', './checkpoints/ditto_pytorch')
CFG_PKL = os.getenv('CFG_PKL', './checkpoints/ditto_cfg/v0.4_hubert_cfg_pytorch.pkl')


def allowed_file(filename, allowed_extensions):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in allowed_extensions


def load_sdk():
    """Load StreamSDK with GPU manager."""
    logger.info(f"Initializing SDK with DATA_ROOT={DATA_ROOT}, CFG_PKL={CFG_PKL}")
    return StreamSDK(CFG_PKL, DATA_ROOT)


def generate_task_id():
    """Generate unique task ID."""
    return str(uuid.uuid4())


@app.route('/')
def index():
    """Main page - UI interface."""
    if os.getenv('ENABLE_UI', 'true').lower() != 'true':
        return jsonify({'error': 'UI interface is disabled'}), 403

    # Import UI HTML
    try:
        with open('templates/index.html', 'r', encoding='utf-8') as f:
            return f.read()
    except FileNotFoundError:
        return render_template_string(UI_TEMPLATE)


@app.route('/health', methods=['GET'])
def health():
    """
    Health check endpoint.
    ---
    tags:
      - Health
    responses:
      200:
        description: Service is healthy
        schema:
          type: object
          properties:
            status:
              type: string
              example: healthy
            timestamp:
              type: number
            gpu_manager:
              type: object
            gpu_info:
              type: object
    """
    try:
        status = {
            'status': 'healthy',
            'timestamp': time.time(),
            'gpu_manager': gpu_manager.get_status(),
            'gpu_info': get_gpu_info(),
            'config': {
                'data_root': DATA_ROOT,
                'cfg_pkl': CFG_PKL,
            }
        }
        return jsonify(status), 200
    except Exception as e:
        logger.error(f"Health check failed: {e}")
        return jsonify({
            'status': 'unhealthy',
            'error': str(e)
        }), 500


@app.route('/api/generate', methods=['POST'])
def api_generate():
    """
    Generate talking head video from audio and image.
    ---
    tags:
      - Generation
    consumes:
      - multipart/form-data
    parameters:
      - name: audio
        in: formData
        type: file
        required: true
        description: Audio file (WAV, MP3, etc.)
      - name: image
        in: formData
        type: file
        required: true
        description: Source image (PNG, JPG, etc.)
      - name: max_size
        in: formData
        type: integer
        required: false
        default: 1920
        description: Maximum image size
      - name: crop_scale
        in: formData
        type: number
        required: false
        default: 2.3
        description: Crop scale factor
      - name: emo
        in: formData
        type: integer
        required: false
        default: 4
        description: Emotion parameter (0-7)
      - name: fade_in
        in: formData
        type: integer
        required: false
        default: -1
        description: Fade in frames
      - name: fade_out
        in: formData
        type: integer
        required: false
        default: -1
        description: Fade out frames
    responses:
      200:
        description: Task created successfully
        schema:
          type: object
          properties:
            task_id:
              type: string
            status:
              type: string
            message:
              type: string
      400:
        description: Invalid request
      500:
        description: Internal server error
    """
    if os.getenv('ENABLE_API', 'true').lower() != 'true':
        return jsonify({'error': 'API interface is disabled'}), 403

    try:
        # Validate files
        if 'audio' not in request.files or 'image' not in request.files:
            return jsonify({'error': 'Both audio and image files are required'}), 400

        audio_file = request.files['audio']
        image_file = request.files['image']

        if audio_file.filename == '' or image_file.filename == '':
            return jsonify({'error': 'Empty filename'}), 400

        if not allowed_file(audio_file.filename, ALLOWED_AUDIO_EXTENSIONS):
            return jsonify({'error': f'Invalid audio format. Allowed: {ALLOWED_AUDIO_EXTENSIONS}'}), 400

        if not allowed_file(image_file.filename, ALLOWED_IMAGE_EXTENSIONS):
            return jsonify({'error': f'Invalid image format. Allowed: {ALLOWED_IMAGE_EXTENSIONS}'}), 400

        # Generate task ID
        task_id = generate_task_id()

        # Save uploaded files
        audio_filename = secure_filename(f"{task_id}_{audio_file.filename}")
        image_filename = secure_filename(f"{task_id}_{image_file.filename}")

        audio_path = UPLOAD_FOLDER / audio_filename
        image_path = UPLOAD_FOLDER / image_filename
        output_path = OUTPUT_FOLDER / f"{task_id}_output.mp4"

        audio_file.save(str(audio_path))
        image_file.save(str(image_path))

        # Get parameters
        params = {
            'max_size': int(request.form.get('max_size', 1920)),
            'crop_scale': float(request.form.get('crop_scale', 2.3)),
            'emo': int(request.form.get('emo', 4)),
            'fade_in': int(request.form.get('fade_in', -1)),
            'fade_out': int(request.form.get('fade_out', -1)),
        }

        # Create task
        tasks[task_id] = {
            'status': 'pending',
            'created_at': time.time(),
            'audio_path': str(audio_path),
            'image_path': str(image_path),
            'output_path': str(output_path),
            'params': params,
            'progress': 0,
            'error': None
        }

        # Start processing in background
        import threading
        thread = threading.Thread(target=process_task, args=(task_id,))
        thread.daemon = True
        thread.start()

        return jsonify({
            'task_id': task_id,
            'status': 'pending',
            'message': 'Task created successfully. Use /api/status/<task_id> to check progress.'
        }), 200

    except Exception as e:
        logger.error(f"Error in generate: {e}\n{traceback.format_exc()}")
        return jsonify({'error': str(e)}), 500


def process_task(task_id: str):
    """Process generation task in background."""
    try:
        task = tasks[task_id]
        task['status'] = 'processing'
        task['started_at'] = time.time()

        logger.info(f"Processing task {task_id}")

        # Get SDK from GPU manager
        sdk = gpu_manager.get_model(load_sdk)

        # Build kwargs
        setup_kwargs = {k: v for k, v in task['params'].items() if k in ['max_size', 'crop_scale']}
        run_kwargs = {
            'fade_in': task['params'].get('fade_in', -1),
            'fade_out': task['params'].get('fade_out', -1),
        }

        more_kwargs = {
            'setup_kwargs': setup_kwargs,
            'run_kwargs': run_kwargs
        }

        # Run inference
        run_inference(
            sdk,
            task['audio_path'],
            task['image_path'],
            task['output_path'],
            more_kwargs
        )

        # Update task status
        task['status'] = 'completed'
        task['completed_at'] = time.time()
        task['progress'] = 100

        logger.info(f"Task {task_id} completed successfully")

    except Exception as e:
        logger.error(f"Error processing task {task_id}: {e}\n{traceback.format_exc()}")
        task['status'] = 'failed'
        task['error'] = str(e)
        task['completed_at'] = time.time()


@app.route('/api/status/<task_id>', methods=['GET'])
def api_status(task_id: str):
    """
    Get task status.
    ---
    tags:
      - Status
    parameters:
      - name: task_id
        in: path
        type: string
        required: true
        description: Task ID
    responses:
      200:
        description: Task status
        schema:
          type: object
      404:
        description: Task not found
    """
    if task_id not in tasks:
        return jsonify({'error': 'Task not found'}), 404

    task = tasks[task_id].copy()

    # Add download URL if completed
    if task['status'] == 'completed':
        task['download_url'] = f"/api/download/{task_id}"

    return jsonify(task), 200


@app.route('/api/download/<task_id>', methods=['GET'])
def api_download(task_id: str):
    """
    Download generated video.
    ---
    tags:
      - Generation
    parameters:
      - name: task_id
        in: path
        type: string
        required: true
        description: Task ID
    responses:
      200:
        description: Video file
      404:
        description: Task or file not found
    """
    if task_id not in tasks:
        return jsonify({'error': 'Task not found'}), 404

    task = tasks[task_id]

    if task['status'] != 'completed':
        return jsonify({'error': 'Task not completed yet'}), 400

    output_path = Path(task['output_path'])

    if not output_path.exists():
        return jsonify({'error': 'Output file not found'}), 404

    return send_file(
        str(output_path),
        mimetype='video/mp4',
        as_attachment=True,
        download_name=f"ditto_output_{task_id}.mp4"
    )


@app.route('/api/gpu/status', methods=['GET'])
def api_gpu_status():
    """
    Get GPU status.
    ---
    tags:
      - GPU
    responses:
      200:
        description: GPU status
    """
    return jsonify(gpu_manager.get_status()), 200


@app.route('/api/gpu/offload', methods=['POST'])
def api_gpu_offload():
    """
    Force GPU model offload.
    ---
    tags:
      - GPU
    responses:
      200:
        description: Model offloaded successfully
    """
    try:
        gpu_manager.force_offload()
        return jsonify({'message': 'Model offloaded successfully'}), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


# Simple UI template (will be replaced with full HTML file)
UI_TEMPLATE = """
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Ditto TalkingHead</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 1200px; margin: 0 auto; padding: 20px; }
        .error { color: red; }
        .success { color: green; }
        .info { color: blue; }
    </style>
</head>
<body>
    <h1>Ditto TalkingHead</h1>
    <p>Please check <code>templates/index.html</code> for the full UI.</p>
    <p>API Documentation: <a href="/docs">/docs</a></p>
    <p>Health Check: <a href="/health">/health</a></p>
</body>
</html>
"""


if __name__ == '__main__':
    port = int(os.getenv('PORT', 8000))
    host = os.getenv('HOST', '0.0.0.0')

    logger.info(f"Starting Ditto TalkingHead service on {host}:{port}")
    logger.info(f"UI enabled: {os.getenv('ENABLE_UI', 'true')}")
    logger.info(f"API enabled: {os.getenv('ENABLE_API', 'true')}")
    logger.info(f"MCP enabled: {os.getenv('ENABLE_MCP', 'true')}")
    
    # Preload model to GPU at startup
    preload = os.getenv('PRELOAD_MODEL', 'true').lower() == 'true'
    if preload:
        logger.info("Preloading model to GPU...")
        try:
            sdk = gpu_manager.get_model(load_sdk)
            logger.info("Model preloaded successfully")
        except Exception as e:
            logger.error(f"Failed to preload model: {e}")
            logger.warning("Service will start anyway, model will load on first request")

    app.run(host=host, port=port, debug=False, threaded=True)
