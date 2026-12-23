"""Helpers shared by the tooling tests."""

import contextlib
import importlib.util
import io
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[2]


def load_tool(name):
    """Imports tool/<name>.py, which is a script and not on the import path."""
    spec = importlib.util.spec_from_file_location(name, SOURCE / 'tool' / f'{name}.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def capture(call, *args, **kwargs):
    """The result of [call] with what it wrote to stdout and stderr."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        result = call(*args, **kwargs)
    return result, out.getvalue(), err.getvalue()
