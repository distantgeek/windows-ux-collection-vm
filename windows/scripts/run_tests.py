#!/usr/bin/env python3
"""
Generic pywinauto test template for Windows UX data collection.
Customize APP_PATH and TEST_SEQUENCE for your specific application.
"""

import sys
import json
import time
import uuid
from datetime import datetime
from pathlib import Path

try:
    import pywinauto
    from pywinauto import Application, Desktop
    import psutil
except ImportError:
    print("Missing dependencies. Install: pip install pywinauto psutil")
    sys.exit(1)

# ========== CONFIGURATION ==========
APP_PATH = r"C:\Path\To\YourApp.exe"  # CHANGE THIS
APP_NAME = "YourApplication"          # CHANGE THIS
OUTPUT_DIR = Path("C:/ux_data")
# ====================================

def generate_session_id():
    return str(uuid.uuid4())

def get_timestamp():
    return datetime.utcnow().isoformat() + "Z"

def launch_app():
    """Start the target application."""
    print(f"Launching {APP_NAME}...")
    try:
        app = Application(backend="uia").start(APP_PATH)
        time.sleep(2)  # Wait for app to load
        return app
    except Exception as e:
        print(f"Failed to launch app: {e}")
        sys.exit(1)

def generic_test_sequence(app):
    """Generic test sequence - CUSTOMIZE THIS for your app."""
    telemetry = []
    
    try:
        # Find main window (customize the title regex)
        main_window = app.window(title_re=f".*{APP_NAME}.*")
        main_window.wait("ready", timeout=10)
        print(f"Main window found: {main_window.window_text()}")
        
        # Example: Click a button
        # main_window.child_window(title="Start", control_type="Button").click()
        # telemetry.append({"event": "click", "element": "Start", "time": get_timestamp()})
        
        # Example: Type text
        # edit = main_window.child_window(auto_id="textBox1")
        # edit.type_keys("Test input{ENTER}")
        # telemetry.append({"event": "type", "element": "textBox1", "time": get_timestamp()})
        
        # Placeholder - replace with actual test steps
        print("WARNING: Using generic test sequence. Customize TEST_SEQUENCE for your app.")
        time.sleep(5)  # Simulate some activity
        
    except Exception as e:
        print(f"Error in test sequence: {e}")
        telemetry.append({"event": "error", "message": str(e), "time": get_timestamp()})
    
    return telemetry

def save_telemetry(session_id, start_time, telemetry, recording_file=None):
    """Save telemetry data to JSON."""
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    data = {
        "session_id": session_id,
        "timestamp_start": start_time,
        "timestamp_end": get_timestamp(),
        "app_name": APP_NAME,
        "app_path": APP_PATH,
        "events": telemetry,
        "recording_file": recording_file
    }
    
    output_file = OUTPUT_DIR / f"telemetry_{session_id[:8]}.json"
    with open(output_file, 'w') as f:
        json.dump(data, f, indent=2)
    print(f"Telemetry saved: {output_file}")
    return output_file

def main():
    session_id = generate_session_id()
    start_time = get_timestamp()
    recording_file = None
    
    # Accept command line arg for output file
    if len(sys.argv) > 2 and sys.argv[1] == "-o":
        output_override = sys.argv[2]
    else:
        output_override = None
    
    print(f"Session ID: {session_id}")
    print(f"Start time: {start_time}")
    
    # Launch app
    app = launch_app()
    
    # Run test sequence
    telemetry = generic_test_sequence(app)
    
    # Save telemetry
    output_file = save_telemetry(session_id, start_time, telemetry, recording_file)
    
    # Close app (optional)
    try:
        app.kill()
        print("Application closed.")
    except:
        pass
    
    print("Test complete.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
