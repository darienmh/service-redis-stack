#!/bin/sh
set -eu
echo "--- Deploying service ---"

# Load environment variables robustly.
echo "Loading environment variables from .env..."
if [ ! -f ./.env ]; then
    echo "Error: ./.env does not exist"
    exit 1
fi
set -a
# shellcheck disable=SC1091
. ./.env
set +a

# Validate required variables
: "${CONTAINER_NAME:?Error: CONTAINER_NAME is not set in .env}"
: "${REDIS_EXTERNAL_PORT:=6379}"

echo "Stack:    $CONTAINER_NAME"
echo "Workdir:  $(pwd)"

# Remove the previous stack if it exists
echo "Removing previous stack (if any)..."
docker stack rm "$CONTAINER_NAME" 2>/dev/null || true
sleep 5

# Deploy
echo "Deploying stack..."
docker stack deploy -c docker-compose-stack.yml "$CONTAINER_NAME"
echo "Waiting for the service to start..."
sleep 10

echo "--- Checking service status ---"
i=1
max_attempts=5
while [ $i -le $max_attempts ]; do
    if docker service ps "${CONTAINER_NAME}_redis" 2>/dev/null | grep -q "Running"; then
        echo "The service was deployed successfully."
        # We do not print the password. Connection string without credentials:
        echo "Connection: redis://localhost:${REDIS_EXTERNAL_PORT}/0 (use your REDIS_PASSWORD)"
        echo "--- Deployment complete ---"
        exit 0
    fi
    echo "Attempt $i: service not ready yet, waiting..."
    i=$((i + 1))
    sleep 5
done

echo "Error: the service failed to start after several attempts."
docker service logs "${CONTAINER_NAME}_redis" 2>/dev/null || echo "No logs available yet."
exit 1
