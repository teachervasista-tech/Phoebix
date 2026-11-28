"""Write build\\version_info.txt for PyInstaller, so Phoebix.exe shows its version in File Properties.

Usage: python tools\\make_version_info.py <output path>
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from phx import __version__  # noqa: E402

parts = [int(p) for p in __version__.split(".")] + [0] * 4
numbers = tuple(parts[:4])
text = f"""VSVersionInfo(
  ffi=FixedFileInfo(filevers={numbers}, prodvers={numbers}, mask=0x3f, flags=0x0, OS=0x40004,
                    fileType=0x1, subtype=0x0, date=(0, 0)),
  kids=[
    StringFileInfo([StringTable('040904B0', [
      StringStruct('CompanyName', 'Phoebix'),
      StringStruct('FileDescription', 'Phoebix Pharmacy'),
      StringStruct('FileVersion', '{__version__}'),
      StringStruct('InternalName', 'Phoebix'),
      StringStruct('OriginalFilename', 'Phoebix.exe'),
      StringStruct('ProductName', 'Phoebix Pharmacy'),
      StringStruct('ProductVersion', '{__version__}')])]),
    VarFileInfo([VarStruct('Translation', [1033, 1200])])
  ]
)
"""
target = Path(sys.argv[1])
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(text, encoding="utf-8")
print(f"Version info {__version__} -> {target}")
