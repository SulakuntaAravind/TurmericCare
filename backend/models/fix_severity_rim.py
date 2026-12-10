"""Run once inside the backend's models folder:  python fix_severity_rim.py
Sets the Blotch/Leaf-Spot lesion settings to the validated values (de 15, hue 12, erode 0.005)
in pipeline_config.json. Keeps a backup as pipeline_config.backup.json. Works for the MobileNet and DINOv2 configs."""
import json, shutil, pathlib
p = pathlib.Path("pipeline_config.json")
c = json.loads(p.read_text()); shutil.copy(p, "pipeline_config.backup.json")
print("before:", c["colour"]); c["colour"].update(de=15.0, hue=12.0, erode=0.005)
p.write_text(json.dumps(c, indent=2)); print("after: ", c["colour"])
