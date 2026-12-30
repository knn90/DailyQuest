import json
import subprocess
import sys

name = sys.argv[1]
devices = json.loads(subprocess.run(["xcrun", "simctl", "list", "devices", "available", "-j"], capture_output=True, text=True, check=True).stdout)["devices"]

def version(runtime):
    return [int(part) for part in runtime.rsplit("iOS-", 1)[1].split("-")]

newest_first = sorted((runtime for runtime in devices if ".iOS-" in runtime), key=version, reverse=True)
print(next(device["udid"] for runtime in newest_first for device in devices[runtime] if device["name"] == name))
