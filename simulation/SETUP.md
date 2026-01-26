# AlohaMini Simulation Setup Guide

This guide will help you run the AlohaMini simulation in a clean, isolated environment using Docker. This keeps your local system clean while providing all necessary ROS 2 dependencies.

## Prerequisites

- Docker installed and running
- X11 forwarding support (for GUI applications like RViz2 and Gazebo)
- At least 4GB of free disk space

## Quick Start (TL;DR)

```bash
# 1. Allow X11 forwarding (one-time setup)
xhost +local:docker

# 2. Navigate to simulation directory
cd simulation

# 3. Build the Docker image (first time only, takes ~10-15 minutes)
docker build -t alohamini-sim:latest -f Dockerfile .

# 4. Run the simulation (automatically builds workspace on first run)
./run_simulation.sh          # For RViz2 visualization (recommended)
# OR
./run_gazebo_headless.sh      # For Gazebo headless mode (no GUI, avoids GPU issues)
# OR
./run_gazebo.sh               # For Gazebo with GUI (may crash on some GPUs)
```

**That's it!** The scripts handle everything else automatically.

### Checklist

- [ ] Docker installed and running (`docker --version`)
- [ ] X11 forwarding enabled (`xhost +local:docker`)
- [ ] Docker image built (`alohamini-sim:latest`)
- [ ] Ready to run simulation

## Step-by-Step Setup

### Step 1: Install Docker (if not already installed)

```bash
# Check if Docker is installed
docker --version

# If not installed, install Docker on Fedora:
sudo dnf install -y docker docker-compose
sudo systemctl enable --now docker
sudo usermod -aG docker $USER

# Log out and log back in for group changes to take effect
```

### Step 2: Allow X11 Forwarding for Docker

```bash
# Allow X11 connections from Docker containers
xhost +local:docker

# To make this permanent, add to ~/.bashrc:
echo "xhost +local:docker" >> ~/.bashrc
```

### Step 3: Build the Docker Image

```bash
cd simulation
docker build -t alohamini-sim:latest -f Dockerfile .
```

This will:
- Use ROS 2 Humble (Ubuntu 22.04) as base
- Install all ROS 2 dependencies
- Install Gazebo and RViz2
- Install colcon build tools
- Set up the workspace

### Step 4: Run the Simulation

The convenience scripts (`run_simulation.sh`, `run_gazebo.sh`, `run_gazebo_headless.sh`) automatically:
- Build the workspace if needed
- Start the appropriate simulation

**Recommended:** Start with `./run_simulation.sh` (RViz2 visualization) as it's most reliable.

## Alternative: Using Docker Compose (Optional)

The `docker-compose.yml` file is provided as an alternative to the convenience scripts. It's not used by default, but you can use it for interactive development:

```bash
# Build and start container
docker-compose up -d

# Enter the container interactively
docker-compose exec alohamini-sim bash

# Inside the container:
source /opt/ros/humble/setup.bash
colcon build
source install/setup.bash
ros2 launch Aloha display.launch.py

# Stop the container
docker-compose down
```

**Note:** The convenience scripts (`run_*.sh`) are recommended for most users as they handle everything automatically.

## Interactive Development Mode

For development and debugging, you can run an interactive container:

```bash
docker run --rm -it \
  --network=host \
  -e DISPLAY=$DISPLAY \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v $(pwd):/workspace \
  -w /workspace \
  alohamini-sim:latest \
  bash
```

Then inside the container:
```bash
source /opt/ros/humble/setup.bash
colcon build
source install/setup.bash
ros2 launch Aloha display.launch.py
```

## Using uv for Python Dependencies (Optional)

If you need to manage additional Python dependencies separately from ROS packages, you can use `uv` inside the container:

```bash
# Enter the container
docker run --rm -it \
  --network=host \
  -e DISPLAY=$DISPLAY \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v $(pwd):/workspace \
  -w /workspace \
  alohamini-sim:latest \
  bash

# Inside container, install uv
curl -LsSf https://astral.sh/uv/install.sh | sh
source $HOME/.cargo/env

# Create a virtual environment with uv
uv venv
source .venv/bin/activate

# Install Python packages
uv pip install <package-name>
```

**Note:** ROS 2 packages are system-level dependencies and should be managed through apt/rosdep, not uv. Use uv only for additional Python tooling or scripts.

## Troubleshooting

### RViz2 Segmentation Fault

**Symptom:** RViz2 crashes with segfault in `libc.so.6` (visible in `dmesg`)

**Cause:** This is typically a non-critical OpenGL/X11 compatibility issue in the Docker container. The simulation continues to work even if RViz2 crashes.

**Workarounds:**
1. **Already handled** - The `run_simulation.sh` script now uses `LIBGL_ALWAYS_SOFTWARE=1` to avoid segfaults
2. **Ignore it** - If the simulation works, any remaining segfaults are harmless
3. **Restart RViz2** - If RViz2 crashes, simply restart it:
   ```bash
   ./run_simulation.sh
   ```

**Note:** Software rendering (`LIBGL_ALWAYS_SOFTWARE=1`) may be slightly slower but more stable in Docker containers.

**Note:** This is a known issue with GUI applications in Docker containers and doesn't affect the core simulation functionality.

### Gazebo Issues

**Robot not visible in Gazebo:**
- The robot spawns successfully but may not be visible due to:
  - Camera position: Try resetting the view (View → Reset View or press `Home`)
  - Duplicate wheel names: The URDF has links and joints with the same names (wheel1, wheel2, wheel3), which causes Gazebo warnings. The robot should still spawn, but may have rendering issues.
  - GPU errors: If you see `amdgpu` or `libGL` errors, Gazebo may have rendering problems. The simulation should still work, but the GUI might be slow or unresponsive.

**Gazebo GUI crashes:**
- If Gazebo GUI crashes (exit code -11), it's often due to GPU/OpenGL driver incompatibility
- **Solution:** Use `./run_gazebo_headless.sh` for headless mode (no GUI), or use `./run_simulation.sh` for RViz2 visualization instead
- The robot model should still be spawned even if the GUI crashes (check the terminal for "Successfully spawned entity")

**To verify the robot spawned:**
```bash
# In another terminal, check if the model exists
docker exec <container_id> gz model --list
# Or check ROS topics
docker exec <container_id> ros2 topic list | grep robot
```

### X11 Display Issues

If you see errors like "cannot connect to X server":
```bash
# Check X11 forwarding
echo $DISPLAY
# Should show something like :0 or :1

# Allow Docker access
xhost +local:docker

# Verify X11 socket is accessible
ls -la /tmp/.X11-unix
```

### Permission Issues

If you get permission errors:
```bash
# Add your user to docker group (requires logout/login)
sudo usermod -aG docker $USER
```

### Build Errors

If colcon build fails:
```bash
# Enter the container interactively to debug
docker run --rm -it \
  --network=host \
  -e DISPLAY=$DISPLAY \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v $(pwd):/workspace \
  -w /workspace \
  alohamini-sim:latest \
  bash
```

## Notes

- The workspace is mounted as a volume, so changes to your code persist
- The container is ephemeral (--rm flag), so it's cleaned up after use
- All ROS 2 dependencies are isolated in the container
- Your local system remains clean
- Build artifacts (`build/`, `install/`, `log/`) are ignored by git (see `.gitignore`)
