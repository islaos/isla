# Entry point of `python -m islaplugin`.
import os

from .cli import main

# The wrapper's path to this package: helpers and git must not inherit it.
os.environ.pop("PYTHONPATH", None)
raise SystemExit(main())
