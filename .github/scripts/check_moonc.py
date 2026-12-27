"""Read 'moon version --all' and require moonc 1.0.0-rc3 or later."""

import re
import sys


def supported(version):
    match = re.fullmatch(
        r"v?(\d+)\.(\d+)\.(\d+)(?:-rc\.?(\d+))?(?:\+[\w.-]+)?", version
    )
    if not match:
        return False
    major, minor, patch, rc = match.groups()
    release = (int(major), int(minor), int(patch))
    if release != (1, 0, 0):
        return release > (1, 0, 0)
    return rc is None or int(rc) >= 3


if __name__ == "__main__":
    report = sys.stdin.read()
    print(report, end="")
    versions = re.findall(r"^moonc[ \t]+(\S+)", report, re.MULTILINE)
    if len(versions) != 1 or not supported(versions[0]):
        sys.exit("Expected a single moonc version >= 1.0.0-rc3 in moon version --all")
