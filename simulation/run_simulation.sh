#!/bin/bash
# Convenience script to run AlohaMini simulation in Docker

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

# Run RViz2 visualization
echo "Starting AlohaMini simulation in RViz2..."
echo "Note: If you see segfaults in dmesg, they're harmless. Use LIBGL_ALWAYS_SOFTWARE=1 to avoid them."
docker run --rm -it \
    --network=host \
    -e DISPLAY=$DISPLAY \
    -e LIBGL_ALWAYS_SOFTWARE=1 \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$SCRIPT_DIR":/workspace \
    -w /workspace \
    alohamini-sim:latest \
    bash -c "source install/setup.bash && ros2 launch Aloha display.launch.py"
