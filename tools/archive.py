"""Create a stable ZIP with UTF-8 paths and executable permissions on macOS."""

from pathlib import Path
import sys
import os
from datetime import datetime, timezone
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def pack(folder: Path) -> None:
    if not folder.is_dir():
        raise SystemExit("Expected a release directory")
    epoch = os.environ.get("SOURCE_DATE_EPOCH")
    day = (datetime.fromtimestamp(int(epoch), timezone.utc) if epoch
           else datetime.now(timezone.utc)).date()
    with ZipFile(folder.name + ".zip", "x", compression=ZIP_DEFLATED) as archive:
        for path in sorted(folder.rglob("*")):
            if path.is_symlink():
                raise SystemExit(f"Unexpected symlink in release: {path}")
            if not path.is_file() or path.name.startswith("."):
                continue
            # Use one UTC release date for all files and omit local timestamps.
            item = ZipInfo(path.relative_to(folder.parent).as_posix(),
                           (day.year, day.month, day.day, 0, 0, 0))
            item.create_system = 3
            item.external_attr = (0o100755 if path.stat().st_mode & 0o111 else 0o100644) << 16
            archive.writestr(item, path.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
