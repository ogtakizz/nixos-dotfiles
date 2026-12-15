#!/usr/bin/env python3

import hashlib
import json
import os
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import time


def emit(value):
    sys.stdout.write(json.dumps(value, separators=(",", ":"), ensure_ascii=False) + "\n")
    sys.stdout.flush()


def image_info(data):
    if data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) >= 24:
        width, height = struct.unpack(">II", data[16:24])
        return "image/png", "png", width, height
    if data.startswith((b"GIF87a", b"GIF89a")) and len(data) >= 10:
        width, height = struct.unpack("<HH", data[6:10])
        return "image/gif", "gif", width, height
    if data.startswith(b"BM") and len(data) >= 26:
        width, height = struct.unpack("<ii", data[18:26])
        return "image/bmp", "bmp", abs(width), abs(height)
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        if len(data) >= 30 and data[12:16] == b"VP8X":
            width = 1 + int.from_bytes(data[24:27], "little")
            height = 1 + int.from_bytes(data[27:30], "little")
            return "image/webp", "webp", width, height
        return "image/webp", "webp", 0, 0
    if data.startswith(b"\xff\xd8"):
        index = 2
        while index + 4 <= len(data):
            if data[index] != 0xFF:
                index += 1
                continue
            marker = data[index + 1]
            index += 2
            if marker in (0xD8, 0xD9) or 0xD0 <= marker <= 0xD7:
                continue
            if index + 2 > len(data):
                break
            length = int.from_bytes(data[index:index + 2], "big")
            if length < 2 or index + length > len(data):
                break
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                height, width = struct.unpack(">HH", data[index + 3:index + 7])
                return "image/jpeg", "jpg", width, height
            index += length
        return "image/jpeg", "jpg", 0, 0
    return None


def atomic_write(path, data):
    directory = os.path.dirname(path)
    os.makedirs(directory, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".clipboard-", dir=directory)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        # Readers only see the complete new payload or the previous file.
        os.replace(temporary, path)
    except Exception:
        try:
            os.unlink(temporary)
        except OSError:
            pass
        raise


def capture(state_dir):
    clipboard_state = os.environ.get("CLIPBOARD_STATE", "data").lower()
    if clipboard_state in ("sensitive", "clear", "nil"):
        return

    try:
        types = subprocess.run(
            ["wl-paste", "--list-types"],
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=3,
        ).stdout.decode("utf-8", "replace").splitlines()
    except (OSError, subprocess.TimeoutExpired):
        types = []
    # Password managers mark sensitive clipboard selections through this offered MIME.
    if any(item.strip().lower() == "x-kde-passwordmanagerhint" for item in types):
        return

    data = sys.stdin.buffer.read()
    if not data:
        return

    digest = hashlib.sha256(data).hexdigest()
    os.makedirs(state_dir, exist_ok=True)
    marker = os.path.join(state_dir, "suppress-next-hash")
    try:
        with open(marker, "r", encoding="ascii") as stream:
            marker_lines = stream.read().splitlines()
        expected = marker_lines[0] if marker_lines else ""
        expires = float(marker_lines[1]) if len(marker_lines) > 1 else 0
        # A short-lived marker prevents restoring an entry from re-adding itself.
        if expected == digest and time.time() - expires <= 5:
            os.unlink(marker)
            emit({"type": "suppressed", "hash": digest})
            return
        if time.time() - expires > 5:
            os.unlink(marker)
    except FileNotFoundError:
        pass
    except OSError:
        pass

    image = image_info(data)
    if not image and "image/svg+xml" in types and b"<svg" in data[:1024].lower():
        image = ("image/svg+xml", "svg", 0, 0)
    if image:
        mime, extension, width, height = image
        kind = "image"
        preview = ""
    else:
        try:
            text = data.decode("utf-8")
        except UnicodeDecodeError:
            return
        if not text.strip():
            return
        mime = "text/plain;charset=utf-8"
        extension = "txt"
        kind = "text"
        width = 0
        height = 0
        preview = " ".join(text.split())[:240]

    relative_path = os.path.join("data", digest + "." + extension)
    payload_path = os.path.join(state_dir, relative_path)
    if not os.path.exists(payload_path):
        atomic_write(payload_path, data)
    emit({
        "type": "entry",
        "id": digest,
        "hash": digest,
        "kind": kind,
        "mime": mime,
        "timestamp": int(time.time() * 1000),
        "preview": preview,
        "payloadPath": payload_path,
        "width": width,
        "height": height,
        "size": len(data),
    })


def watch(state_dir):
    stopping = False
    child = None

    def stop(_signal, _frame):
        nonlocal stopping
        stopping = True
        if child and child.poll() is None:
            child.terminate()

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    delay = 1

    while not stopping:
        executable = shutil.which("wl-paste")
        if not executable:
            emit({"type": "status", "available": False, "message": "wl-paste is missing; install wl-clipboard"})
            time.sleep(delay)
            delay = min(delay * 2, 30)
            continue

        emit({"type": "status", "available": True, "message": "Clipboard watcher is running"})
        child = subprocess.Popen(
            [executable, "--no-newline", "--watch", sys.executable, os.path.abspath(__file__), "capture", state_dir],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            bufsize=0,
        )
        try:
            while not stopping and child.poll() is None:
                line = child.stdout.readline()
                if line:
                    try:
                        json.loads(line.decode("utf-8"))
                        sys.stdout.buffer.write(line)
                        sys.stdout.buffer.flush()
                    except (UnicodeDecodeError, json.JSONDecodeError):
                        continue
            result = child.wait()
        except Exception:
            if child.poll() is None:
                child.terminate()
            result = child.wait()
        finally:
            child = None

        if stopping:
            break
        emit({"type": "status", "available": False, "message": "Clipboard watcher stopped; restarting"})
        time.sleep(delay)
        delay = min(delay * 2, 30) if result != 0 else 1


def copy(state_dir, digest, mime, payload_path):
    if not shutil.which("wl-copy"):
        emit({"type": "copy-error", "message": "wl-copy is missing; install wl-clipboard"})
        return 127
    try:
        with open(payload_path, "rb") as stream:
            data = stream.read()
        if not data:
            emit({"type": "copy-error", "message": "Clipboard entry is empty"})
            return 1
        os.makedirs(state_dir, exist_ok=True)
        marker = os.path.join(state_dir, "suppress-next-hash")
        atomic_write(marker, (digest + "\n" + str(time.time())).encode("ascii"))
        args = ["wl-copy", "--type", mime] if mime else ["wl-copy"]
        result = subprocess.run(args, input=data, check=False)
        if result.returncode != 0:
            try:
                os.unlink(marker)
            except OSError:
                pass
            emit({"type": "copy-error", "message": "wl-copy failed"})
            return result.returncode
        emit({"type": "copy-ok"})
        return 0
    except OSError as error:
        emit({"type": "copy-error", "message": str(error)})
        return 1


def main():
    if len(sys.argv) < 2:
        return 2
    mode = sys.argv[1]
    if mode == "watch" and len(sys.argv) == 3:
        watch(sys.argv[2])
        return 0
    if mode == "capture" and len(sys.argv) == 3:
        capture(sys.argv[2])
        return 0
    if mode == "prepare" and len(sys.argv) == 3:
        os.makedirs(os.path.join(sys.argv[2], "data"), exist_ok=True)
        return 0
    if mode == "delete" and len(sys.argv) == 3:
        try:
            os.unlink(sys.argv[2])
        except FileNotFoundError:
            pass
        except OSError as error:
            emit({"type": "delete-error", "message": str(error)})
            return 1
        return 0
    if mode == "copy" and len(sys.argv) == 6:
        return copy(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5])
    return 2


if __name__ == "__main__":
    sys.exit(main())
