# ============================================================
# compute_sem.py
# Interval-based Structural Evolution Maintainability (SEM)
# Auto-detects MenuCal and NutriCompass projects
# ============================================================

import os
import re
import csv
import json
import argparse
import difflib
import hashlib
from datetime import datetime, timedelta
from typing import Dict, List, Tuple, Optional

# ============================================================
# CONFIG
# ============================================================

ROOT_DIR = "."
PROJECT_NAME = None

SEM_WEIGHTS = {
    "RI": 0.35,
    "GFR": 0.20,
    "FSS": 0.25,
    "SCR": 0.20,
}

# ============================================================
# Utilities
# ============================================================

def ensure_weights_sum_to_one(weights: Dict[str, float]) -> None:
    s = sum(weights.values())
    if abs(s - 1.0) > 1e-9:
        raise ValueError(f"SEM weights must sum to 1.0, got {s}")

def extract_date(name: str) -> Optional[datetime]:
    m = re.search(r"(\d{8})", name)
    if not m:
        return None
    return datetime.strptime(m.group(1), "%Y%m%d")

def safe_read_text(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read()
    except Exception:
        return ""

def count_lines(path: str) -> int:
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return sum(1 for _ in f)
    except Exception:
        return 0

def file_hash(path: str) -> str:
    h = hashlib.blake2b(digest_size=16)
    try:
        with open(path, "rb") as f:
            while True:
                chunk = f.read(1024 * 1024)
                if not chunk:
                    break
                h.update(chunk)
        return h.hexdigest()
    except Exception:
        return ""

def iter_swift_files(folder_path: str) -> List[str]:
    out = []
    for root, _, files in os.walk(folder_path):
        for fn in files:
            if fn.endswith(".swift"):
                out.append(os.path.join(root, fn))
    return out

def minmax_normalize(value: float, vmin: float, vmax: float) -> float:
    if vmax == vmin:
        return 0.0
    val = (value - vmin) / (vmax - vmin)
    return max(0.0, min(1.0, val))


def resolve_snapshot_content_root(snapshot_path: str) -> str:
    src_candidate = os.path.join(snapshot_path, "src")
    if os.path.isdir(src_candidate) and iter_swift_files(src_candidate):
        return src_candidate
    return snapshot_path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Compute interval-based Structural Evolution Maintainability (SEM)."
    )
    parser.add_argument(
        "--snapshot-path",
        dest="snapshot_paths",
        action="append",
        default=[],
        help=(
            "Absolute or relative path to a snapshot directory. "
            "Repeat this flag to provide multiple snapshots in chronological order."
        ),
    )
    return parser.parse_args()

# ============================================================
# Auto-detect projects (same logic as ssm.py)
# ============================================================

def detect_projects(root_dir: str) -> List[str]:
    detected_projects = []

    for folder in os.listdir(root_dir):
        project_path = os.path.join(root_dir, folder)

        if not os.path.isdir(project_path):
            continue

        for sub in os.listdir(project_path):
            if re.match(rf"{folder}_backup_\d{{8}}", sub):
                detected_projects.append(folder)
                break

    # Also support repositories where backups are top-level folders like
    # <Project>_backup_YYYYMMDD directly under root_dir.
    top_level_pattern = re.compile(r"^(?P<name>.+)_backup_\d{8}$")
    for folder in os.listdir(root_dir):
        folder_path = os.path.join(root_dir, folder)
        if not os.path.isdir(folder_path):
            continue
        m = top_level_pattern.match(folder)
        if m:
            detected_projects.append(m.group("name"))

    # Keep stable order while removing duplicates.
    return list(dict.fromkeys(detected_projects))


def find_fallback_snapshot_root(root_dir: str) -> Optional[str]:
    """
    Find a best-effort Swift source root when no backup snapshots exist.
    Preference order: src/, <ProjectName>App/, <ProjectName>/, then largest
    top-level Swift-bearing directory (de-prioritizing test folders).
    """
    inferred_name = infer_project_name(root_dir)

    preferred = [
        os.path.join(root_dir, "src"),
        os.path.join(root_dir, f"{inferred_name}App"),
        os.path.join(root_dir, inferred_name),
        os.path.join(root_dir, "Sources"),
        os.path.join(root_dir, "App"),
    ]

    for candidate in preferred:
        if os.path.isdir(candidate) and iter_swift_files(candidate):
            return candidate

    ranked: List[Tuple[int, int, str]] = []
    for name in os.listdir(root_dir):
        path = os.path.join(root_dir, name)
        if not os.path.isdir(path):
            continue
        if name.startswith("."):
            continue
        if name in {"build", "artifacts"}:
            continue
        if name.endswith(".xcodeproj"):
            continue

        swift_count = len(iter_swift_files(path))
        if swift_count == 0:
            continue

        # Prefer non-test directories when counts are close.
        test_penalty = 1 if "test" in name.lower() else 0
        ranked.append((test_penalty, -swift_count, path))

    if not ranked:
        return None

    ranked.sort()
    return ranked[0][2]


def infer_project_name(root_dir: str) -> str:
    """
    Infer project name for fallback mode.
    Priority:
      1) Explicit PROJECT_NAME config
      2) *.xcodeproj folder name
      3) Root directory name
    """
    if PROJECT_NAME:
        return PROJECT_NAME

    for item in os.listdir(root_dir):
        if item.endswith(".xcodeproj"):
            return os.path.splitext(item)[0]

    return os.path.basename(os.path.abspath(root_dir))

# ============================================================
# Diff + File stats
# ============================================================

def diff_file_lines(path_a: str, path_b: str) -> Tuple[int, int]:
    a_text = safe_read_text(path_a).splitlines()
    b_text = safe_read_text(path_b).splitlines()
    added = deleted = 0
    for line in difflib.ndiff(a_text, b_text):
        if line.startswith("+ "):
            added += 1
        elif line.startswith("- "):
            deleted += 1
    return added, deleted

def diff_added_deleted(prev_root: str, curr_root: str) -> Tuple[int, int]:
    prev_files = {os.path.relpath(p, prev_root): p for p in iter_swift_files(prev_root)}
    curr_files = {os.path.relpath(p, curr_root): p for p in iter_swift_files(curr_root)}
    all_keys = set(prev_files.keys()).union(curr_files.keys())

    added = deleted = 0

    for key in all_keys:
        p_prev = prev_files.get(key)
        p_curr = curr_files.get(key)

        if p_prev and p_curr:
            if file_hash(p_prev) == file_hash(p_curr):
                continue
            a, d = diff_file_lines(p_prev, p_curr)
            added += a
            deleted += d
        elif p_curr:
            added += count_lines(p_curr)
        elif p_prev:
            deleted += count_lines(p_prev)

    return added, deleted

def snapshot_file_stats(snapshot_root: str) -> Dict[str, float]:
    files = iter_swift_files(snapshot_root)
    locs = [count_lines(p) for p in files]
    total = sum(locs)
    mx = max(locs) if locs else 0
    if locs:
        mean = total / len(locs)
        var = sum((x - mean) ** 2 for x in locs) / len(locs)
    else:
        var = 0.0
    return {
        "TotalLOC": float(total),
        "MaxLOC": float(mx),
        "VarLOC": float(var),
    }

def compute_sem_interval(prev_root: str, curr_root: str) -> Dict[str, float]:
    added, deleted = diff_added_deleted(prev_root, curr_root)

    prev_stats = snapshot_file_stats(prev_root)
    curr_stats = snapshot_file_stats(curr_root)

    RI = float(deleted) / float(added + 1)
    GFR = prev_stats["MaxLOC"] - curr_stats["MaxLOC"]
    delta_var = abs(curr_stats["VarLOC"] - prev_stats["VarLOC"])

    SCR = (
        (prev_stats["TotalLOC"] - curr_stats["TotalLOC"]) /
        prev_stats["TotalLOC"]
        if prev_stats["TotalLOC"] > 0 else 0.0
    )

    return {
        "RI": RI,
        "GFR": GFR,
        "delta_var": delta_var,
        "SCR": SCR,
        "Added": added,
        "Deleted": deleted,
    }

# ============================================================
# Pipeline
# ============================================================

def main():
    ensure_weights_sum_to_one(SEM_WEIGHTS)
    args = parse_args()
    external_snapshot_paths = args.snapshot_paths

    print("🔍 Auto-detecting projects...")

    projects = detect_projects(ROOT_DIR)
    fallback_snapshot_root: Optional[str] = None
    use_external_snapshots = len(external_snapshot_paths) > 0

    if use_external_snapshots:
        validated_paths = []
        for p in external_snapshot_paths:
            ap = os.path.abspath(p)
            if not os.path.isdir(ap):
                raise RuntimeError(f"Snapshot path does not exist or is not a directory: {ap}")
            validated_paths.append(ap)
        external_snapshot_paths = validated_paths
        projects = [infer_project_name(ROOT_DIR)]
        print("ℹ Using externally provided snapshot paths.")
        for idx, p in enumerate(external_snapshot_paths, start=1):
            print(f"   [{idx}] {p}")

    if not projects and not use_external_snapshots:
        fallback_snapshot_root = find_fallback_snapshot_root(ROOT_DIR)
        if fallback_snapshot_root:
            projects = [infer_project_name(ROOT_DIR)]
            print("ℹ No backup snapshots found; using working tree fallback mode.")
            print(f"   Source root: {fallback_snapshot_root}")
        else:
            raise RuntimeError(
                f"No projects with snapshot folders found in: {os.getcwd()}"
            )

    print(f"📦 Detected projects: {projects}")

    for PROJECT_NAME in projects:

        print(f"\n🚀 Processing project: {PROJECT_NAME}")

        project_root = os.path.join(ROOT_DIR, PROJECT_NAME)
        PROJECT_PREFIX = f"{PROJECT_NAME}_backup_"

        OUTPUT_INTERVAL_CSV = f"{PROJECT_NAME.lower()}_sem_intervals.csv"
        OUTPUT_SUMMARY_JSON = f"{PROJECT_NAME.lower()}_sem_summary.json"

        snapshots: List[Tuple[datetime, str, str]] = []

        if use_external_snapshots:
            for idx, snap_path in enumerate(external_snapshot_paths, start=1):
                base_name = os.path.basename(os.path.normpath(snap_path))
                inferred_date = extract_date(base_name) or (datetime(1970, 1, 1) + timedelta(days=idx))
                snapshots.append((
                    inferred_date,
                    base_name or f"snapshot_{idx}",
                    resolve_snapshot_content_root(snap_path),
                ))
        elif fallback_snapshot_root is not None:
            snapshots.append((datetime.now(), "working_tree", fallback_snapshot_root))
        else:
            # Support both nested backups (<project>/<project>_backup_YYYYMMDD)
            # and top-level backups (<project>_backup_YYYYMMDD).
            candidate_entries: List[Tuple[str, str]] = []

            if os.path.isdir(project_root):
                candidate_entries.extend(
                    (name, os.path.join(project_root, name))
                    for name in os.listdir(project_root)
                )

            candidate_entries.extend(
                (name, os.path.join(ROOT_DIR, name))
                for name in os.listdir(ROOT_DIR)
            )

            seen_paths = set()
            for name, path in candidate_entries:
                if path in seen_paths:
                    continue
                seen_paths.add(path)

                if not os.path.isdir(path):
                    continue
                if not name.startswith(PROJECT_PREFIX):
                    continue

                d = extract_date(name)
                if d:
                    snapshots.append((d, name, path))

        snapshots.sort(key=lambda x: x[0])

        if len(snapshots) < 2:
            print(f"⚠ Not enough snapshots for {PROJECT_NAME} (need at least 2)")
            if fallback_snapshot_root is not None:
                print("   Add backup folders like <Project>_backup_YYYYMMDD to compute SEM intervals.")
            continue

        raw_rows = []

        for i in range(1, len(snapshots)):
            d0, f0, prev_root = snapshots[i - 1]
            d1, f1, curr_root = snapshots[i]

            raw = compute_sem_interval(prev_root, curr_root)

            raw_rows.append({
                "from": d0.strftime("%Y-%m-%d"),
                "to": d1.strftime("%Y-%m-%d"),
                "from_snapshot": f0,
                "to_snapshot": f1,
                **raw,
            })

        RI_vals = [r["RI"] for r in raw_rows]
        GFR_vals = [r["GFR"] for r in raw_rows]
        SCR_vals = [r["SCR"] for r in raw_rows]
        delta_vals = [r["delta_var"] for r in raw_rows]

        RI_min, RI_max = min(RI_vals), max(RI_vals)
        GFR_min, GFR_max = min(GFR_vals), max(GFR_vals)
        SCR_min, SCR_max = min(SCR_vals), max(SCR_vals)
        delta_max = max(delta_vals)

        sem_rows = []

        for r in raw_rows:

            FSS = 1.0 - (r["delta_var"] / delta_max) if delta_max > 0 else 1.0

            RI_norm = minmax_normalize(r["RI"], RI_min, RI_max)
            GFR_norm = minmax_normalize(r["GFR"], GFR_min, GFR_max)
            SCR_norm = minmax_normalize(r["SCR"], SCR_min, SCR_max)
            FSS_norm = max(0.0, min(1.0, FSS))

            SEM = (
                SEM_WEIGHTS["RI"] * RI_norm +
                SEM_WEIGHTS["GFR"] * GFR_norm +
                SEM_WEIGHTS["FSS"] * FSS_norm +
                SEM_WEIGHTS["SCR"] * SCR_norm
            )

            sem_rows.append({
                "from": r["from"],
                "to": r["to"],
                "from_snapshot": r["from_snapshot"],
                "to_snapshot": r["to_snapshot"],
                "RI": r["RI"],
                "GFR": r["GFR"],
                "FSS": FSS,
                "SCR": r["SCR"],
                "RI_norm": RI_norm,
                "GFR_norm": GFR_norm,
                "FSS_norm": FSS_norm,
                "SCR_norm": SCR_norm,
                "SEM": SEM,
                "Added": r["Added"],
                "Deleted": r["Deleted"],
            })

        csv_path = os.path.join(os.getcwd(), OUTPUT_INTERVAL_CSV)

        with open(csv_path, "w", newline="", encoding="utf-8") as f:
            fieldnames = list(sem_rows[0].keys())
            w = csv.DictWriter(f, fieldnames=fieldnames)
            w.writeheader()
            w.writerows(sem_rows)

        summary = {
            "project_name": PROJECT_NAME,
            "weights": SEM_WEIGHTS,
            "interval_count": len(sem_rows),
            "mean_SEM": sum(r["SEM"] for r in sem_rows) / len(sem_rows),
            "output_csv": csv_path,
        }

        json_path = os.path.join(os.getcwd(), OUTPUT_SUMMARY_JSON)

        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(summary, f, indent=2)

        print(f"✅ Finished {PROJECT_NAME}")
        print(f"📄 CSV:  {csv_path}")
        print(f"📄 JSON: {json_path}")

    print("\n🎯 All detected projects processed.")

if __name__ == "__main__":
    main()