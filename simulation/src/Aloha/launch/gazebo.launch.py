import os
import tempfile
import atexit
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import IncludeLaunchDescription, TimerAction
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch_ros.actions import Node

def generate_launch_description():
    # Get package directory
    bringup_dir = get_package_share_directory('Aloha')
    
    # URDF file path
    urdf_path = os.path.join(bringup_dir, 'urdf', 'Aloha.urdf')
    
    # Read URDF file
    with open(urdf_path, 'r') as f:
        robot_description = f.read()
    
    # For Gazebo, we need to strip XML declaration and fix duplicate names
    # Create a version for Gazebo spawn
    urdf_for_gazebo = robot_description
    # Remove XML declaration
    if urdf_for_gazebo.startswith('<?xml'):
        end_decl = urdf_for_gazebo.find('?>')
        if end_decl != -1:
            urdf_for_gazebo = urdf_for_gazebo[end_decl + 2:].lstrip()
    
    # Create temporary URDF file for Gazebo (without XML declaration)
    temp_urdf = tempfile.NamedTemporaryFile(mode='w', suffix='.urdf', delete=False)
    temp_urdf.write(urdf_for_gazebo)
    temp_urdf.close()
    temp_urdf_path = temp_urdf.name
    
    # Register cleanup function to delete temp file on exit
    def cleanup_temp_file():
        try:
            if os.path.exists(temp_urdf_path):
                os.unlink(temp_urdf_path)
        except Exception:
            pass  # Ignore errors during cleanup
    
    atexit.register(cleanup_temp_file)
    
    # Gazebo launch
    gazebo_launch = IncludeLaunchDescription(
        PythonLaunchDescriptionSource([
            os.path.join(get_package_share_directory('gazebo_ros'), 'launch', 'gazebo.launch.py')
        ]),
        launch_arguments={'world': 'empty'}.items()
    )
    
    # Robot state publisher
    robot_state_publisher = Node(
        package='robot_state_publisher',
        executable='robot_state_publisher',
        name='robot_state_publisher',
        output='screen',
        parameters=[{
            'robot_description': robot_description,
            'use_sim_time': True
        }]
    )
    
    # Joint state publisher (publishes default joint positions)
    joint_state_publisher = Node(
        package='joint_state_publisher',
        executable='joint_state_publisher',
        name='joint_state_publisher',
        output='screen',
        parameters=[{
            'use_sim_time': True
        }]
    )
    
    # Spawn model in Gazebo using temp file without XML declaration
    # Use longer delay to ensure Gazebo is fully ready
    # Note: Duplicate wheel names cause warnings but spawn should still work
    spawn_entity = TimerAction(
        period=5.0,  # Increased delay to ensure Gazebo is fully ready
        actions=[
            Node(
                package='gazebo_ros',
                executable='spawn_entity.py',
                arguments=[
                    '-entity', 'Aloha',
                    '-file', temp_urdf_path,
                    '-x', '0', '-y', '0', '-z', '0.5'  # Higher Z for better visibility
                ],
                output='screen'
            )
        ]
    )
    
    return LaunchDescription([
        gazebo_launch,
        robot_state_publisher,
        joint_state_publisher,
        spawn_entity
    ])
