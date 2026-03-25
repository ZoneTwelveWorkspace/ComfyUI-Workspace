# Use NVIDIA CUDA 12.8 runtime as base image for Blackwell support (sm_100, sm_120)
FROM nvidia/cuda:12.8.0-cudnn-runtime-ubuntu24.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
# Add uv and venv to path
ENV PATH="/home/comfy/.local/bin:/home/comfy/venv/bin:$PATH"

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3.12 \
    python3.12-venv \
    python3.12-dev \
    git \
    wget \
    curl \
    ca-certificates \
    build-essential \
    libgl1 \
    libglx-mesa0 \
    libglib2.0-0 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Create a non-root user (addressing UID 1000 conflict in Ubuntu 24.04)
RUN if id -u 1000 >/dev/null 2>&1; then userdel -r $(id -un 1000); fi && \
    useradd -m -u 1000 comfy

USER comfy
WORKDIR /home/comfy/ComfyUI

# Install uv for ultra-fast package management
RUN curl -LsSf https://astral.sh/uv/install.sh | sh

# Create virtual environment using uv
RUN uv venv /home/comfy/venv

# Install PyTorch 2.7.0 with CUDA 12.8 support via uv
# Increased timeout to 300s to handle slow NVIDIA/PyTorch index responses
RUN uv pip install --no-cache --timeout 300 \
    --extra-index-url https://pypi.org/simple \
    torch==2.7.0 torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128

# Copy requirements and install dependencies via uv
COPY --chown=comfy:comfy requirements.txt .
RUN uv pip install --no-cache -r requirements.txt

# Copy the rest of the application
COPY --chown=comfy:comfy . .

# Expose ComfyUI port
EXPOSE 8188

# Command to run ComfyUI
ENTRYPOINT ["python3", "main.py", "--listen", "0.0.0.0"]