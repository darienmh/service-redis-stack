#!/bin/sh
set -eu
echo "--- Building image ---"

# Check required files
for file in .env redis-stack.conf entrypoint.sh Dockerfile; do
    if [ ! -f "$file" ]; then
        echo "Error: required file $file not found"
        exit 1
    fi
done

# Load environment variables robustly (supports values with spaces).
echo "Loading environment variables from .env..."
set -a
# shellcheck disable=SC1091
. ./.env
set +a

# Validate required variables
: "${IMAGE_NAME:?Error: IMAGE_NAME is not set in .env}"
: "${REDIS_IMAGE:=redis/redis-stack-server}"
: "${REDIS_VERSION:=latest}"

# Create the multiarch builder if it doesn't exist.
if ! docker buildx inspect multiarch-builder >/dev/null 2>&1; then
    echo "Creating buildx builder 'multiarch-builder'..."
    docker buildx create --name multiarch-builder --use
    docker buildx inspect --bootstrap
fi

echo "Image:    $IMAGE_NAME"
echo "Base:     $REDIS_IMAGE:$REDIS_VERSION"
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  --build-arg REDIS_IMAGE="$REDIS_IMAGE" \
  --build-arg REDIS_VERSION="$REDIS_VERSION" \
  -t "$IMAGE_NAME:$REDIS_VERSION" \
  -t "$IMAGE_NAME:latest" \
  --push .
