#!/usr/bin/env python3
import argparse
from zipfile import ZipFile


parser = argparse.ArgumentParser(description="Check that an APK contains only arm64-v8a libraries.")
parser.add_argument("apk")
args = parser.parse_args()

with ZipFile(args.apk) as apk:
    entries = [entry.filename for entry in apk.infolist()
               if entry.filename.startswith("lib/") and not entry.is_dir()]
abis = {entry.split("/", 2)[1] for entry in entries}
if abis != {"arm64-v8a"} or not any(entry.endswith(".so") for entry in entries):
    raise SystemExit(f"{args.apk}: expected native libraries only under lib/arm64-v8a/, found {sorted(abis)}")
print(f"{args.apk}: lib/ ABI arm64-v8a")
