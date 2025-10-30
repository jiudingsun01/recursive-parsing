import os
import pathlib, shutil

root = pathlib.Path(os.path.join("lite_result", "gpt-4.1"))
dest = pathlib.Path(os.path.join("lite_result", "gpt-4.1_flat"))
dest.mkdir(parents=True, exist_ok=True)

for inst_dir in root.iterdir():
    csv_path = inst_dir / "execution_results.csv"
    if csv_path.exists():
        shutil.copy(csv_path, dest / f"{inst_dir.name}.csv")

print("Flattened results to", dest)