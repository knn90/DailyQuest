import os, subprocess
seen = set()
when = 0
log = subprocess.run(["git", "-c", "core.quotePath=false", "log", "-m", "--first-parent", "--format=@%ct", "--name-only"], capture_output=True, text=True, check=True).stdout
for line in log.splitlines():
    if line.startswith("@"):
        when = int(line[1:])
    elif line and line not in seen:
        seen.add(line)
        if os.path.isfile(line):
            os.utime(line, (when, when))
