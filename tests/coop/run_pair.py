"""Launch two local Godot games with separate temporary saves and a loopback ENet link.

After the editor has imported the project, run
    python tests/coop/run_pair.py bedtime --godot /path/to/godot
"""

import argparse
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent


def run_pair(engine, scenario):
    with tempfile.TemporaryDirectory(prefix="echo-pair-") as path:
        folder = Path(path)
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.bind(("127.0.0.1", 0))
            port = str(probe.getsockname()[1])
        processes = {}
        try:
            for role in ("host", "guest"):
                home = folder / role
                home.mkdir()
                env = os.environ.copy()
                for key in ("HOME", "APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME",
                            "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
                    env[key] = str(home)
                command = [
                    engine, "--headless", "--audio-driver", "Dummy", "--path", str(ROOT),
                    "--log-file", str(home / "game.log"),
                    "--script", f"res://tests/coop/{scenario}.gd",
                    "--", role, port, folder.as_posix()
                ]
                with (home / "console.log").open("wb") as stream:
                    processes[role] = subprocess.Popen(
                        command, env=env, stdout=stream, stderr=subprocess.STDOUT
                    )
            deadline = time.monotonic() + 300
            while time.monotonic() < deadline:
                codes = [proc.poll() for proc in processes.values()]
                if None not in codes or any(c not in (None, 0) for c in codes):
                    break
                time.sleep(0.1)
        finally:
            for proc in processes.values():
                if proc.poll() is None:
                    proc.kill()
                proc.wait()

        ok = True
        for role, proc in processes.items():
            log = (folder / role / "console.log").read_text(encoding="utf8", errors="replace")
            passed = proc.returncode == 0 and "Total failures 0" in log and "ERROR:" not in log
            print(f"{scenario} / {role} / {log.count('PASS ')} checks / {'PASS' if passed else 'FAIL'}")
            if not passed:
                errors = [line for line in log.splitlines() if "ERROR:" in line]
                print("\n".join(errors[:10]))
                print(log[-1000:])
            ok &= passed
        return 0 if ok else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=sorted(p.stem for p in HERE.glob("*.gd") if p.stem != "session"))
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    raise SystemExit(run_pair(args.godot, args.case))
