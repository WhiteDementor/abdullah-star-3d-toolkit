# Cabinet Builder v0.27.1

## Launch

Use Autodesk 3ds Max 2023 with centimeter units and system scale 1.0. Save a backup scene and use Scripting > Run Script to open `scripts/CabinetBuilder.ms`. The launcher validates the embedded archive checksum, extracts the runtime into local application data, and opens the builder via Max's embedded Python. It does not require a separate Python installation to launch in Max. 

The archive contains Python and MAXScript implementation, documentation, examples, UI icons and test scripts. It does not include native appliance models or client scenes. Appliances saved by users locally should only be redistributed with permission.

## Inspect the embedded source

The following standard-library Python snippet extracts the bundled source for review. Run it from the repository root, outside 3ds Max. The included guide and tests can be inspected in the resulting directory.

```python
import base64, hashlib, io, zipfile
from pathlib import Path

source = Path("scripts/CabinetBuilder.ms").read_text(encoding="utf-8-sig")
payload = base64.b64decode(source.rpartition("\n--AS_BUNDLE_BEGIN--\n")[2].partition("\n--AS_BUNDLE_END--")[0])
assert hashlib.sha256(payload).hexdigest() == "0d4bec720c6f259e14c37dc8dc3c1422b86c8300e451b03c7c2a090ebcd6d450"
root = Path("cabinet-builder-source").resolve()
with zipfile.ZipFile(io.BytesIO(payload)) as archive:
    for entry in archive.infolist():
        target = (root / entry.filename).resolve()
        if root not in target.parents:
            raise ValueError("Unsafe archive path")
        if entry.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(archive.read(entry))
```

## Verification

The original embedded archive checksum was verified before publication. This is not a runtime test. Test launch, a simple cabinet, a multi-cabinet run, door styling and save/reopen in a disposable scene before production use. Compatibility beyond the target Max version is not established.
