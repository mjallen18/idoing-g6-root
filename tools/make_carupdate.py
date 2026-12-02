#!/usr/bin/env python3
"""Build and check `carupdate` files for the QZD G6 head unit's recovery loader.

The stock recovery runs a file named `carupdate` from USB storage as root on every
recovery boot. The file format (reverse engineered from the recovery binary):

    offset 0   u32 little-endian   magic 0x55CC77FF   (bytes FF 77 CC 55)
    offset 4   u32 little-endian   payload length (must equal file size - 12)
    offset 8   4 bytes             ignored
    offset 12  payload             anything execv() can run: an ELF or a #! script

    The whole file must be larger than 1023 bytes.

Subcommands:
    build   SCRIPT -o OUT [--embed PLACEHOLDER=FILE ...]
    render  SCRIPT --embed PLACEHOLDER=FILE ... --output OUT     (plain script, no header)
    check   FILE [FILE ...]         (re-implements the recovery's checks)
"""
import argparse
import base64
import re
import struct
import sys

MAGIC = 0x55CC77FF
HEADER = 12
MIN_SIZE = 0x3FF  # payload must make the file strictly larger than 1023 bytes
MARKER = b"QZDMKTIME:"  # only required when ro.gen.product.hwid == 1
MIN_MKTIME = 0x013416C80001D4C0  # 20190920-120000, as "%d-%d"


def render(script: bytes, embeds):
    for placeholder, path in embeds:
        data = base64.b64encode(open(path, "rb").read().replace(b"\r\n", b"\n"))
        token = placeholder.encode()
        if script.count(token) != 1:
            sys.exit(f"placeholder {placeholder} must appear exactly once in the script")
        script = script.replace(token, data)
    left = re.findall(rb"__[A-Z_]+__", script)
    if left:
        sys.exit(f"unreplaced placeholder(s): {left}")
    if b"\r" in script:
        sys.exit("scripts must use LF line endings")
    return script


def build(payload: bytes) -> bytes:
    if not payload.startswith(b"#!") and not payload.startswith(b"\x7fELF"):
        sys.exit("payload must start with a shebang or be an ELF file")
    if b"QZDMKTIME:" not in payload:
        print("warning: no QZDMKTIME marker (only matters if ro.gen.product.hwid is 1)", file=sys.stderr)
    while len(payload) + HEADER <= MIN_SIZE:
        payload += b"# padding: the whole file must be larger than 1023 bytes\n"
    return struct.pack("<II", MAGIC, len(payload)) + b"\0" * 4 + payload


def check(data: bytes, hwid: int = 7) -> str:
    """Mirror of QZD::checkUpdateBinfileAndCreatRealUpdateFile (recovery binary 0x38598)."""
    size = len(data)
    if size <= MIN_SIZE:
        return "REJECT: file is not larger than 1023 bytes"
    magic, length, _ = struct.unpack("<III", data[:HEADER])
    if magic != MAGIC:
        return f"REJECT: bad magic {magic:#010x}"
    if length != (size & 0xFFFFFFFF) - HEADER:
        return "REJECT: length field does not equal file size - 12"
    if hwid != 1:
        return "ACCEPT"
    payload = data[HEADER:]
    for w10 in range(length, 0, -1):
        if payload[w10 - 1 : w10] == b":" and payload[w10 - 10 : w10 - 1] == b"QZDMKTIME":
            text = payload[w10:].split(b"\0")[0]
            if len(text) <= 14:
                return "REJECT (hwid=1): make-time string too short"
            m = re.match(rb"\s*(-?\d+)-(-?\d+)", text)
            if not m:
                return "REJECT (hwid=1): make-time is not two numbers"
            value = ((int(m.group(1)) & 0xFFFFFFFF) << 32) | (int(m.group(2)) & 0xFFFFFFFF)
            return "ACCEPT (hwid=1)" if value > MIN_MKTIME else "REJECT (hwid=1): make-time too old"
    return "REJECT (hwid=1): no QZDMKTIME marker"


def load(path):
    return open(path, "rb").read().replace(b"\r\n", b"\n")


def parse_embed(items):
    out = []
    for item in items:
        placeholder, _, path = item.partition("=")
        if not path:
            sys.exit(f"--embed expects PLACEHOLDER=FILE, got {item!r}")
        out.append((placeholder, path))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="turn a script into a carupdate file")
    b.add_argument("script")
    b.add_argument("-o", "--output", required=True)
    b.add_argument("--embed", action="append", default=[], help="PLACEHOLDER=FILE: base64 of FILE replaces PLACEHOLDER")
    r = sub.add_parser("render", help="apply --embed substitutions to a plain script")
    r.add_argument("script")
    r.add_argument("--embed", action="append", default=[])
    r.add_argument("--output", required=True)
    c = sub.add_parser("check", help="run the recovery's file checks")
    c.add_argument("file", nargs="+")
    a = ap.parse_args()
    if a.cmd in ("build", "render"):
        payload = render(load(a.script), parse_embed(a.embed))
        blob = build(payload) if a.cmd == "build" else payload
        open(a.output, "wb").write(blob)
        result = check(blob) if a.cmd == "build" else "rendered"
        print(f"{a.output}: {len(blob)} bytes, {result}")
    else:
        bad = 0
        for f in a.file:
            res = check(open(f, "rb").read())
            print(f"{f}: {res}")
            bad += res.startswith("REJECT")
        sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
