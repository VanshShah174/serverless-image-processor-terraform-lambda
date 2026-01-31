#!/bin/bash
set -e

echo "🚀 Building Lambda Layer with Pillow (No Volume Mount)..."

# Get directories
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$( cd "$SCRIPT_DIR/.." && pwd )"
TERRAFORM_DIR="$PROJECT_DIR/terraform"

# Create terraform directory
mkdir -p "$TERRAFORM_DIR"

# Check Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker not found"
    exit 1
fi

if ! docker info &> /dev/null 2>&1; then
    echo "❌ Docker not running"
    exit 1
fi

echo "📦 Building layer without volume mounts..."

# Create a temporary container and copy files out
CONTAINER_ID=$(docker run -d --platform linux/amd64 python:3.12-slim sleep 30)

echo "📦 Installing Pillow in container..."
docker exec $CONTAINER_ID bash -c "
    pip install --quiet Pillow==10.4.0 -t /tmp/python/lib/python3.12/site-packages/ && \
    cd /tmp && \
    apt-get update -qq && apt-get install -y -qq zip > /dev/null 2>&1 && \
    zip -q -r pillow_layer.zip python/
"

echo "📦 Copying layer from container..."
docker cp $CONTAINER_ID:/tmp/pillow_layer.zip "$TERRAFORM_DIR/pillow_layer.zip"

echo "🧹 Cleaning up container..."
docker rm -f $CONTAINER_ID > /dev/null

if [ -f "$TERRAFORM_DIR/pillow_layer.zip" ]; then
    echo "✅ Layer created successfully!"
    echo "📍 Location: $TERRAFORM_DIR/pillow_layer.zip"
    echo "📊 Size: $(du -h "$TERRAFORM_DIR/pillow_layer.zip" | cut -f1)"
else
    echo "❌ Failed to create layer"
    exit 1
fi