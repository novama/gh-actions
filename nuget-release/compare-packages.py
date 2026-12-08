#!/usr/bin/env python3
# =============================================================================
# Compare Packages
#
# Purpose:  Compare NuGet archive entries and contents without ZIP timestamps or
#           compression details. Duplicate entries and malformed archives fail.
# Used by:  create-release.sh; arguments are the local and downloaded package.
# =============================================================================
import sys
from zipfile import BadZipFile, ZipFile


def same_contents(left, right):
    with ZipFile(left) as first, ZipFile(right) as second:
        first_names = first.namelist()
        second_names = second.namelist()
        if len(first_names) != len(set(first_names)) or len(second_names) != len(set(second_names)):
            return False
        if set(first_names) != set(second_names):
            return False
        for name in first_names:
            if first.getinfo(name).file_size != second.getinfo(name).file_size:
                return False
            with first.open(name) as a, second.open(name) as b:
                while True:
                    chunk = a.read(1024 * 1024)
                    if chunk != b.read(1024 * 1024):
                        return False
                    if not chunk:
                        break
        return True


if __name__ == "__main__":
    try:
        equal = same_contents(sys.argv[1], sys.argv[2])
    except (BadZipFile, OSError, RuntimeError, ValueError, NotImplementedError) as error:
        print(f"Cannot compare package archives: {error}", file=sys.stderr)
        sys.exit(1)
    sys.exit(0 if equal else 1)
