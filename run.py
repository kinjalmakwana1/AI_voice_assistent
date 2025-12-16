#!/usr/bin/env python3
"""
Auto Setup and Run Script

This script automatically:
1. Checks if conda environment exists
2. Sets up environment if needed
3. Runs the main application

Usage:
    python run.py
    OR
    python voice_platform/run.py
"""
import subprocess
import sys
import os
from pathlib import Path


def run_command(cmd, check=True, shell=True):
    """Run shell command and return output"""
    try:
        result = subprocess.run(
            cmd, shell=shell, capture_output=True, text=True, check=check
        )
        return result.stdout.strip(), result.stderr.strip(), result.returncode
    except subprocess.CalledProcessError as e:
        return e.stdout.strip(), e.stderr.strip(), e.returncode


def check_conda():
    """Check if conda or miniconda is available"""
    # Try conda first
    stdout, stderr, code = run_command("conda --version", check=False)
    if code == 0:
        return True
    # Try miniconda
    stdout, stderr, code = run_command("miniconda --version", check=False)
    return code == 0


def check_cuda_available():
    """Check if CUDA is available"""
    try:
        import torch
        return torch.cuda.is_available()
    except ImportError:
        # PyTorch not installed, try nvidia-smi
        stdout, stderr, code = run_command("nvidia-smi", check=False)
        return code == 0


def get_gpu_name():
    """Get GPU name from nvidia-smi"""
    stdout, stderr, code = run_command("nvidia-smi --query-gpu=name --format=csv,noheader", check=False)
    if code == 0 and stdout:
        return stdout.split('\n')[0].strip()
    return None


def detect_hardware():
    """Detect hardware configuration"""
    print("🔍 Detecting hardware configuration...")
    
    has_cuda = check_cuda_available()
    
    if not has_cuda:
        print("❌ No GPU detected (or CUDA not available)")
        return "cpu", "voice_assistant_cpu"
    
    gpu_name = get_gpu_name()
    if not gpu_name:
        print("⚠️  GPU detected but could not determine model")
        return "gpu3080", "voice_assistant_gpu3080"
    
    print(f"✅ GPU detected: {gpu_name}")
    
    gpu_name_lower = gpu_name.lower()
    
    if "3050" in gpu_name_lower:
        print("✅ RTX 3050 detected")
        return "gpu3050", "voice_assistant_gpu3050"
    elif "3080" in gpu_name_lower:
        print("✅ RTX 3080 detected")
        return "gpu3080", "voice_assistant_gpu3080"
    elif "5080" in gpu_name_lower:
        print("✅ RTX 5080 (or newer) detected")
        return "gpu5080", "voice_assistant_gpu5080"
    elif "3060" in gpu_name_lower or "3070" in gpu_name_lower:
        print(f"✅ RTX 30 series detected: {gpu_name}")
        print("   Using RTX 3080 configuration (CUDA 11.8 compatible)")
        return "gpu3080", "voice_assistant_gpu3080"
    else:
        print(f"⚠️  Unknown GPU model: {gpu_name}")
        print("   Using RTX 3080 configuration (CUDA 11.8 compatible)")
        return "gpu3080", "voice_assistant_gpu3080"


def check_environment_exists(env_name):
    """Check if conda environment exists"""
    stdout, stderr, code = run_command(f'conda env list', check=False)
    if code == 0:
        return env_name in stdout
    return False


def setup_environment(env_type, env_name):
    """Set up conda environment"""
    env_files = {
        "cpu": "cpu_env.yml",
        "gpu3080": "gpu3080_env.yml",
        "gpu5080": "gpu5080_env.yml"
    }
    
    if env_type not in env_files:
        print(f"❌ Unknown environment type: {env_type}")
        return False
    
    env_file = env_files[env_type]
    
    # Get script directory
    script_dir = Path(__file__).parent
    env_dir = script_dir / "env"
    env_path = env_dir / env_file
    
    if not env_path.exists():
        print(f"❌ Environment file not found: {env_path}")
        return False
    
    print(f"\n📦 Creating environment: {env_name}")
    print(f"   Using file: {env_file}")
    print("   This may take several minutes...\n")
    
    cmd = f'conda env create -f "{env_path}"'
    stdout, stderr, code = run_command(cmd, check=False)
    
    if code == 0:
        print(f"\n✅ Environment '{env_name}' created successfully!")
        return True
    else:
        print(f"\n❌ Failed to create environment")
        print(f"   Error: {stderr}")
        return False


def run_application(env_name):
    """Run the main application in the conda environment"""
    print("\n" + "=" * 70)
    print("🚀 Starting Application")
    print("=" * 70)
    print()
    
    # Get script directory
    script_dir = Path(__file__).parent
    project_root = script_dir.parent
    
    # Run using conda run (activates environment and runs command)
    cmd = f'conda run -n {env_name} python -m voice_platform.main'
    
    # Change to project root
    os.chdir(project_root)
    
    # Run the application
    print(f"Running: {cmd}\n")
    result = subprocess.run(cmd, shell=True)
    return result.returncode


def main():
    """Main function"""
    print("=" * 70)
    print("🍽️  Restaurant AI Voice Assistant - Auto Setup & Run")
    print("=" * 70)
    print()
    
    # Check conda
    if not check_conda():
        print("❌ Conda not found. Please install Anaconda or Miniconda.")
        print("   Or use: python env/setup_env.py (then manually activate and run)")
        sys.exit(1)
    
    # Detect hardware
    env_type, env_name = detect_hardware()
    
    print(f"\n📋 Selected environment: {env_name}")
    print()
    
    # Check if environment exists
    if not check_environment_exists(env_name):
        print(f"⚠️  Environment '{env_name}' not found.")
        response = input(f"Create '{env_name}' environment? (y/n): ").strip().lower()
        if response not in ['y', 'yes']:
            print("❌ Setup cancelled. Please create environment manually.")
            sys.exit(1)
        
        # Create environment
        success = setup_environment(env_type, env_name)
        if not success:
            print("\n❌ Failed to create environment. Please check errors above.")
            sys.exit(1)
    else:
        print(f"✅ Environment '{env_name}' already exists.")
    
    # Run application
    print()
    exit_code = run_application(env_name)
    sys.exit(exit_code)


if __name__ == "__main__":
    main()

