#!/bin/bash
# Convenience script to run AlohaMini simulation in Gazebo (headless mode)
# Headless mode runs Gazebo server without GUI, avoiding GPU issues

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

# Run Gazebo simulation in HEADLESS mode (no GUI)
echo "Starting AlohaMini simulation in Gazebo (headless mode)..."
echo "NOTE: Gazebo server runs. GUI may open but can be closed - server continues running."
echo "Use RViz2 for visualization if needed."
echo ""
echo "To run truly headless, manually start gzserver:"
echo "  gzserver empty &"
echo "  ros2 launch Aloha gazebo.launch.py"
echo ""
docker run --rm -it \
    --network=host \
    -e DISPLAY=$DISPLAY \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$SCRIPT_DIR":/workspace \
    -w /workspace \
    alohamini-sim:latest \
    bash -c "source install/setup.bash && ros2 launch Aloha gazebo.launch.py"

echo ""
echo "Gazebo is running in headless mode."
echo "Robot should be spawned. Check with:"
echo "  ros2 topic list  # List topics"
echo "  ros2 topic echo /joint_states  # See robot joints"
echo ""
echo "To visualize, run in another terminal:"
echo "  ./run_simulation.sh  # Opens RViz2"
