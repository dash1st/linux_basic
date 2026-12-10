"""Points a hero or monster data file at walk frames made by import_frames.gd.

    python tools/sprites/set_frames.py assets/data/enemies/goblin.tres goblin 4 [frame_time]

Replaces the file's `frames = [...]` with res://assets/sprites/grok/<name>_0.png ...
<name>_<count-1>.png (one ext_resource each, ids "f0", "f1", ...), drops texture ext_resources
nothing uses any more, and sets frame_time when given.
"""
import re
import sys

path, name, count = sys.argv[1], sys.argv[2], int(sys.argv[3])
frame_time = sys.argv[4] if len(sys.argv) > 4 else None
text = open(path, encoding="utf-8").read()
text = re.sub(r'\[ext_resource type="Texture2D" path="res://assets/sprites/grok/%s_\d+\.png" id="f\d+"\]\n' % re.escape(name), "", text)
frames = ", ".join('ExtResource("f%d")' % i for i in range(count))
text = re.sub(r"^frames = .*$", "frames = Array[Texture2D]([%s])" % frames, text, count=1, flags=re.M)
if frame_time:
    text = re.sub(r"^frame_time = .*$", "frame_time = %s" % frame_time, text, count=1, flags=re.M)
new_refs = "".join('[ext_resource type="Texture2D" path="res://assets/sprites/grok/%s_%d.png" id="f%d"]\n' % (name, i, i)
                   for i in range(count))
first = text.index("[ext_resource")
text = text[:first] + new_refs + text[first:]
# Drop texture resources no longer referenced.
for match in re.findall(r'\[ext_resource type="Texture2D"[^\]]* id="([^"]+)"\]\n', text):
    if text.count('ExtResource("%s")' % match) == 0:
        text = re.sub(r'\[ext_resource type="Texture2D"[^\]]* id="%s"\]\n' % re.escape(match), "", text)
open(path, "w", encoding="utf-8", newline="\n").write(text)
print("ok", path, name, count)
