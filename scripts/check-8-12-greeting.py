import os, sys, importlib.util
from rich.console import Console
src, term = sys.argv[1], sys.argv[2]
os.environ["TERM"] = term
spec = importlib.util.spec_from_file_location("sysinfo", src); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.console = Console(record=True, width=80, force_terminal=True, color_system="standard", file=open(os.devnull, "w"))
m.main()
text = m.console.export_text()
import forgekit.console as fc
ok = None
bad = sorted({c for c in text if not fc.drawable(c) and c != "\n" and not c.isspace()})
print(f"greeting, TERM={term}: {len(bad)} kinds of characters the text-console font cannot draw" + (": " + " ".join(f"U+{ord(c):04X}" for c in bad) if bad else ""))
if len(sys.argv) > 3: print(text)
