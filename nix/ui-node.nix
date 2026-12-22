# Node flags for the UI checks, so that process.exit() cannot hang.
# Node 24 deadlocks when a background compile still waits for the main thread
# to collect garbage (nodejs/node#64274, fixed by nodejs/node#66171).
"--no-concurrent-sparkplug --no-concurrent-recompilation"
