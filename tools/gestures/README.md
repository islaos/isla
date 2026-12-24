# Gestures

The scene driver that compares the island's gestures in the sandbox with the gestures mock.

`run-scenes.sh` plays each scene and shoots its end state for `compare_report.py`. The `trace-*.sh` scripts record the island's shape per frame, in the sandbox and in the mock, for `compare_traces.py`. The calendar driver reuses the step language and metrics here.

- How to run it: [`docs/sandbox.md`](../../docs/sandbox.md#comparing-the-gestures-with-their-mock)
- The calendar driver: [`tools/calendar`](../calendar/README.md)

<!-- pages:start -->

## Small folders

- `lib/`: The step language, the reset between scenes, and the code that reads shots and traces.
- `scenes/`: One `.steps` file per group of scenes.

## Files

- `compare_report.py`: Writes /tmp/gestures-compare/index.html: per gesture scene the mock shot beside the sandbox shot, a status and the reasons.
- `compare_traces.py`: Aligns a sandbox frame trace with the mock's for a named motion: settle time, overshoot, RMS error, and an SVG plot.
- `run-scenes.sh`: Plays the gesture scenes (scenes/*.steps) in a running isla sandbox and screenshots each end state for compare_report.py.
- `trace-mock.sh`: Plays a scene of the gestures mock in live mode and records the island's shape on every animation frame as JSON lines.
- `trace-shell.sh`: Plays a named motion (motions.steps) in a running isla sandbox while isladevtrace records DP-2's deck on every frame.

<!-- pages:end -->
