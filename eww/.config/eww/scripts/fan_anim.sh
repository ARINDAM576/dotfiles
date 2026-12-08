#!/usr/bin/env python3
import json
import sys
import time

frame = 0
angle = 0
while True:
    print(json.dumps({"frame": frame, "angle": angle}), flush=True)
    frame = (frame + 1) % 16
    angle = (angle + 4) % 100
    time.sleep(0.04)
