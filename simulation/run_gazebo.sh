#!/bin/bash
# Convenience script to run AlohaMini simulation in Gazebo

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if Docker image exists
if ! docker image inspect alohamini-sim:latest >/dev/null 2>&1; then
    echo "Building Docker image..."
    docker build -t alohamini-sim:latest -f Dockerfile .
fi

# Build workspace (always rebuild to catch changes)
echo "Building ROS 2 workspace..."
docker run --rm \
    --network=host \
    -e DISPLAY=$DISPLAY \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$SCRIPT_DIR":/workspace \
    -w /workspace \
    alohamini-sim:latest \
    bash -c "colcon build"

# Run Gazebo simulation
echo "Starting AlohaMini simulation in Gazebo..."
docker run --rm -it \
    --network=host \
    -e DISPLAY=$DISPLAY \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$SCRIPT_DIR":/workspace \
    -w /workspace \
    alohamini-sim:latest \
    bash -c "source install/setup.bash && ros2 launch Aloha gazebo.launch.py"
