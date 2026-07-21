# ============================================================
# compute_ssm.py
# Snapshot-based Structural State Maintainability (SSM)
# Theory-consistent exponential normalization
# ============================================================

import os
import re
import csv
import json
import math
import argparse
from statistics import median
from datetime import datetime, timedelta
from typing import Dict, List, Tuple, Optional

# ============================================================
# CONFIG
# ============================================================

ROOT_DIR = "."
PROJECT_NAME = None   # "MenuCal" or "NutriCompass" (auto-detected if None)

SSM_WEIGHTS = {
    "CC": 0.15,
    "WMT": 0.20,
    "CBT": 0.25,
    "RFT": 0.20,
    "LCOT": 0.20,
}

# ============================================================
# Utilities
# ============================================================

def ensure_weights_sum_to_one(weights: Dict[str, float]) -> None:
    s = sum(weights.values())
    if abs(s - 1.0) > 1e-9:
        raise ValueError(f"SSM weights must sum to 1.0, got {s}")

def extract_date(name: str) -> Optional[datetime]:
    m = re.search(r"(\d{8})", name)
    if not m:
        return None
    return datetime.strptime(m.group(1), "%Y%m%d")

# ------------------------------------------------------------
# Missing utilities
# ------------------------------------------------------------

def safe_read_text(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read()
    except Exception:
        return ""


SWIFT_KEYWORDS = {
    "if", "else", "for", "while", "switch", "case", "default", "guard",
    "break", "continue", "return", "throw", "catch", "do", "try",
    "func", "class", "struct", "enum", "actor", "protocol", "extension",
    "init", "deinit", "let", "var", "in", "where", "as", "is",
    "true", "false", "nil", "self", "super"
}

# ============================================================
# Swift file iterator
# ============================================================

def iter_swift_files(folder_path: str) -> List[str]:
    out = []
    for root, _, files in os.walk(folder_path):
        for fn in files:
            if fn.endswith(".swift"):
                out.append(os.path.join(root, fn))
    return out


def resolve_snapshot_content_root(snapshot_path: str) -> str:
    src_candidate = os.path.join(snapshot_path, "src")
    if os.path.isdir(src_candidate) and iter_swift_files(src_candidate):
        return src_candidate
    return snapshot_path


def infer_project_name(root_dir: str) -> str:
    if PROJECT_NAME:
        return PROJECT_NAME

    for item in os.listdir(root_dir):
        if item.endswith(".xcodeproj"):
            return os.path.splitext(item)[0]

    return os.path.basename(os.path.abspath(root_dir))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Compute snapshot-based Structural State Maintainability (SSM)."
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
# Regex patterns
# ============================================================

TYPE_DECL_RE = re.compile(
    r"\b(class|struct|enum|actor|protocol|extension)\s+([A-Za-z_]\w*)\b",
    re.MULTILINE
)

FUNC_DECL_RE = re.compile(
    r"\bfunc\s+([A-Za-z_]\w*)\s*\(",
    re.MULTILINE
)

DECISION_TOKENS_RE = re.compile(
    r"\b(if|guard|for|while|case|catch)\b|(\&\&)|(\|\|)|(\?)",
    re.MULTILINE
)

PROPERTY_DECL_RE = re.compile(
    r"^\s*(?:public|private|fileprivate|internal|open)?\s*"
    r"(?:static\s+)?(?:let|var)\s+([A-Za-z_]\w*)\b",
    re.MULTILINE
)

CALL_RE = re.compile(
    r"\b([A-Za-z_]\w*)\s*\(",
    re.MULTILINE
)


# ============================================================
# Helpers
# ============================================================

def strip_strings_and_comments(s: str) -> str:
    s = re.sub(r"//.*?$", "", s, flags=re.MULTILINE)
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.DOTALL)
    s = re.sub(r"\"(?:\\.|[^\"\\])*\"", "\"\"", s)
    return s


def extract_brace_block(text: str, start_index: int) -> Tuple[int, int]:
    open_idx = text.find("{", start_index)
    if open_idx == -1:
        return (-1, -1)

    depth = 0
    i = open_idx
    while i < len(text):
        ch = text[i]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return (open_idx, i + 1)
        i += 1
    return (-1, -1)


def compute_cc_for_function(body_text: str) -> int:
    decisions = 0
    for _ in DECISION_TOKENS_RE.finditer(body_text):
        decisions += 1
    return 1 + decisions


# ============================================================
# Structural Type Container
# ============================================================

class TypeInfo:
    def __init__(self, kind: str, name: str, header: str, body: str):
        self.kind = kind
        self.name = name
        self.header = header
        self.body = body

        self.functions: Dict[str, str] = {}
        self.properties: List[str] = []
        self.cc_per_func: Dict[str, int] = {}


# ============================================================
# Snapshot parser
# ============================================================

def parse_types_and_functions(snapshot_root: str) -> Tuple[
    Dict[str, TypeInfo],
    Dict[str, str]
]:
    """
    Returns:
        types: {TypeName: TypeInfo}
        global_funcs: {funcName: funcBodyText}
    """

    types: Dict[str, TypeInfo] = {}
    global_funcs: Dict[str, str] = {}

    for path in iter_swift_files(snapshot_root):

        raw = safe_read_text(path)
        text = strip_strings_and_comments(raw)

        # --------------------------------------------------
        # STEP 1: Identify type blocks with exact ranges
        # --------------------------------------------------

        type_ranges = []  # (start_index, end_index, TypeInfo)

        for m in TYPE_DECL_RE.finditer(text):
            kind, name = m.group(1), m.group(2)

            header_end = text.find("{", m.end())
            header = (
                text[m.start(): header_end]
                if header_end != -1
                else text[m.start(): m.end()]
            )

            b0, b1 = extract_brace_block(text, m.end())
            if b0 == -1:
                continue

            body = text[b0:b1]

            if name not in types:
                types[name] = TypeInfo(kind, name, header, body)
            else:
                # merge extension bodies
                types[name].body += "\n" + body

            type_ranges.append((b0, b1, types[name]))

        # --------------------------------------------------
        # STEP 2: Assign functions based on actual brace scope
        # --------------------------------------------------

        for fm in FUNC_DECL_RE.finditer(text):
            fname = fm.group(1)
            func_start = fm.start()

            b0, b1 = extract_brace_block(text, fm.end())
            if b0 == -1:
                continue

            fbody = text[b0:b1]

            # Check if function lies inside any type range
            assigned = False
            for t_start, t_end, tinfo in type_ranges:
                if t_start <= func_start < t_end:
                    tinfo.functions[fname] = fbody
                    tinfo.cc_per_func[fname] = compute_cc_for_function(fbody)
                    assigned = True
                    break

            if not assigned:
                # True global function
                global_funcs[fname] = fbody

        # --------------------------------------------------
        # STEP 3: Extract properties per type
        # --------------------------------------------------

        for t in types.values():

            body = t.body

            body_wo_funcs = body
            for fm in FUNC_DECL_RE.finditer(body):
                b0, b1 = extract_brace_block(body, fm.end())
                if b0 != -1:
                    body_wo_funcs = body_wo_funcs.replace(body[b0:b1], "\n")

            props = []
            for pm in PROPERTY_DECL_RE.finditer(body_wo_funcs):
                pname = pm.group(1)
                if pname not in props:
                    props.append(pname)
            t.properties = props

    return types, global_funcs

# ============================================================
# Raw metric wrapper (distribution-ready)
# ============================================================

def compute_snapshot_ssm_metrics_raw(snapshot_root: str) -> Dict[str, object]:
    """
    Wrapper that simply calls the distribution-returning
    compute_snapshot_ssm_metrics(snapshot_root)
    so older pipelines remain compatible.
    """

    return compute_snapshot_ssm_metrics(snapshot_root)

def compute_snapshot_ssm_metrics(snapshot_root: str) -> Dict[str, object]:
    """
    Returns:
    {
        "CC_bar": float,
        "WMT_bar": float,
        "CBT_bar": float,
        "RFT_bar": float,
        "LCOT_bar": float,
        "CC_dist": List[float],
        "WMT_dist": List[float],
        "CBT_dist": List[float],
        "RFT_dist": List[float],
        "LCOT_dist": List[float],
    }
    """

    types, global_funcs = parse_types_and_functions(snapshot_root)

    # --------------------------------------------------------
    # Prepare sets
    # --------------------------------------------------------

    known_types = set(types.keys())

    all_func_names = set(global_funcs.keys())
    for t in types.values():
        all_func_names.update(t.functions.keys())

    # --------------------------------------------------------
    # CC distribution  ( {CC_f} )
    # --------------------------------------------------------

    CC_dist = []

    for t in types.values():
        CC_dist.extend(t.cc_per_func.values())

    for fbody in global_funcs.values():
        CC_dist.append(compute_cc_for_function(fbody))

    CC_bar = sum(CC_dist) / len(CC_dist) if CC_dist else 0.0

    # --------------------------------------------------------
    # WMT distribution  ( {WMT_T} ), eligible types: >= 1 func
    # --------------------------------------------------------

    WMT_dist = []
    WMT_types = [t for t in types.values() if len(t.cc_per_func) > 0]

    for t in WMT_types:
        wmt_t = sum(t.cc_per_func.values())
        WMT_dist.append(float(wmt_t))

    WMT_bar = sum(WMT_dist) / len(WMT_dist) if WMT_dist else 0.0

    # --------------------------------------------------------
    # CBT distribution  ( {CBT_T} )
    # --------------------------------------------------------

    CBT_dist = []

    PROPERTY_TYPE_RE = re.compile(
        r"\b(?:let|var)\s+[A-Za-z_]\w*\s*:\s*([A-Za-z_]\w*)"
    )

    PARAM_TYPE_RE = re.compile(
        r"\(\s*([^)]*)\)"
    )

    RETURN_TYPE_RE = re.compile(
        r"->\s*([A-Za-z_]\w*)"
    )

    PROTOCOL_CONFORMANCE_RE = re.compile(
        r":\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)"
    )

    INSTANTIATION_RE = re.compile(
        r"\b([A-Za-z_]\w*)\s*\("
    )

    for t in types.values():
        deps = set()

        # (i) Property type references
        for m in PROPERTY_TYPE_RE.finditer(t.body):
            candidate = m.group(1)
            if candidate in known_types and candidate != t.name:
                deps.add(candidate)

        # (ii) Parameter types
        for fm in FUNC_DECL_RE.finditer(t.body):
            sig_start = fm.start()
            sig_end = t.body.find("{", sig_start)
            if sig_end == -1:
                continue

            signature = t.body[sig_start:sig_end]

            for pm in PARAM_TYPE_RE.finditer(signature):
                params = pm.group(1)
                for candidate in re.findall(r":\s*([A-Za-z_]\w*)", params):
                    if candidate in known_types and candidate != t.name:
                        deps.add(candidate)

        # (iii) Return types
        for m in RETURN_TYPE_RE.finditer(t.body):
            candidate = m.group(1)
            if candidate in known_types and candidate != t.name:
                deps.add(candidate)

        # (iv) Protocol conformances (from type header)
        for m in PROTOCOL_CONFORMANCE_RE.finditer(t.header):
            conformances = m.group(1).split(",")
            for c in conformances:
                c = c.strip()
                if c in known_types and c != t.name:
                    deps.add(c)

        # (v) Direct instantiation
        for m in INSTANTIATION_RE.finditer(t.body):
            candidate = m.group(1)
            if candidate in known_types and candidate != t.name:
                deps.add(candidate)

        CBT_dist.append(float(len(deps)))

    CBT_bar = sum(CBT_dist) / len(CBT_dist) if CBT_dist else 0.0

    # --------------------------------------------------------
    # RFT distribution  ( {RFT_T} ), eligible types: >= 1 func
    # --------------------------------------------------------

    RFT_dist = []
    RFT_types = [t for t in types.values() if len(t.functions) > 0]

    for t in RFT_types:
        declared = set(t.functions.keys())
        invoked = set()

        for fbody in t.functions.values():
            for m in CALL_RE.finditer(fbody):
                callee = m.group(1)
                if callee in SWIFT_KEYWORDS:
                    continue
                if callee in all_func_names:
                    invoked.add(callee)

        response_set = declared.union(invoked)
        RFT_dist.append(float(len(response_set)))

    RFT_bar = sum(RFT_dist) / len(RFT_dist) if RFT_dist else 0.0

    # --------------------------------------------------------
    # LCOT distribution  ( {LCOT_T} ), eligible types: >= 2 funcs
    # --------------------------------------------------------

    from itertools import combinations

    LCOT_dist = []
    LCOT_types = [t for t in types.values() if len(t.functions) >= 2]

    for t in LCOT_types:
        funcs = list(t.functions.items())
        prop_set = set(t.properties)

        used_props = {}
        for fname, fbody in funcs:
            hits = set()
            for p in prop_set:
                if re.search(rf"\b{re.escape(p)}\b", fbody):
                    hits.add(p)
            used_props[fname] = hits

        P = 0
        Q = 0
        for (f1, _), (f2, _) in combinations(funcs, 2):
            if used_props[f1].intersection(used_props[f2]):
                Q += 1
            else:
                P += 1

        LCOT_dist.append(float(P - Q))

    LCOT_bar = sum(LCOT_dist) / len(LCOT_dist) if LCOT_dist else 0.0
    
    # --------------------------------------------------------
    # Return structure
    # --------------------------------------------------------

    return {
        "CC_bar": CC_bar,
        "WMT_bar": WMT_bar,
        "CBT_bar": CBT_bar,
        "RFT_bar": RFT_bar,
        "LCOT_bar": LCOT_bar,
        "CC_dist": CC_dist,
        "WMT_dist": WMT_dist,
        "CBT_dist": CBT_dist,
        "RFT_dist": RFT_dist,
        "LCOT_dist": LCOT_dist,
    }

# ============================================================
# Exponential normalization (Equation 12–13 in paper)
# ============================================================

def exponential_normalize(project_value: float, distribution: List[float]) -> float:
    """
    X_norm = 1 - exp(-k_X * |X|)
    where k_X = ln(2) / median(|D_X|)

    IMPORTANT:
    If the distribution contains many zeros (common when many types have 0 methods),
    median(|D_X|) can become 0, which would force X_norm to 0 for all snapshots.
    We therefore compute the median over NON-ZERO values.
    """

    if not distribution:
        return 0.0

    abs_nonzero = [abs(x) for x in distribution if abs(x) > 0]

    # If everything is zero, the metric has no usable scale signal
    if not abs_nonzero:
        return 0.0

    med = median(abs_nonzero)
    if med <= 0:
        return 0.0

    k = math.log(2) / med
    val = 1.0 - math.exp(-k * abs(project_value))
    return min(max(val, 0.0), 1.0)

# ============================================================
# Composite SSM (Equation 14)
# ============================================================

def compute_ssm_composite(norm_vals: Dict[str, float]) -> float:
    weighted_sum = 0.0
    for k, w in SSM_WEIGHTS.items():
        weighted_sum += w * norm_vals[k]
    return 1.0 - weighted_sum

# ============================================================
# Pipeline
# ============================================================

def detect_projects(root_dir: str) -> List[str]:
    """
    Detect projects that contain snapshot folders
    like <ProjectName>_backup_YYYYMMDD
    """
    detected_projects = []

    for folder in os.listdir(root_dir):
        project_path = os.path.join(root_dir, folder)

        if not os.path.isdir(project_path):
            continue

        # Look for snapshot folders inside project
        for sub in os.listdir(project_path):
            if re.match(rf"{folder}_backup_\d{{8}}", sub):
                detected_projects.append(folder)
                break

    return detected_projects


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


def main():
    ensure_weights_sum_to_one(SSM_WEIGHTS)
    args = parse_args()
    external_snapshot_paths = args.snapshot_paths

    print("🔍 Auto-detecting projects...")

    projects = detect_projects(ROOT_DIR)
    use_external_snapshots = len(external_snapshot_paths) > 0
    fallback_snapshot_root: Optional[str] = None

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

        OUTPUT_SNAPSHOT_CSV = f"{PROJECT_NAME.lower()}_ssm_snapshots.csv"
        OUTPUT_SUMMARY_JSON = f"{PROJECT_NAME.lower()}_ssm_summary.json"

        # --------------------------------------------
        # Collect snapshot folders
        # --------------------------------------------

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
            for name in os.listdir(project_root):
                if name.startswith(PROJECT_PREFIX):
                    d = extract_date(name)
                    if d:
                        snapshots.append((d, name, os.path.join(project_root, name)))

        snapshots.sort(key=lambda x: x[0])

        if not snapshots:
            print(f"⚠ No snapshots found for {PROJECT_NAME}")
            continue

        print(f"📸 Found {len(snapshots)} snapshots")

        ssm_rows = []

        # --------------------------------------------
        # Compute SSM per snapshot
        # --------------------------------------------

        for d, folder, snapshot_root in snapshots:

            raw = compute_snapshot_ssm_metrics(snapshot_root)

            CC_norm   = exponential_normalize(raw["CC_bar"],   raw["CC_dist"])
            WMT_norm  = exponential_normalize(raw["WMT_bar"],  raw["WMT_dist"])
            CBT_norm  = exponential_normalize(raw["CBT_bar"],  raw["CBT_dist"])
            RFT_norm  = exponential_normalize(raw["RFT_bar"],  raw["RFT_dist"])
            LCOT_norm = exponential_normalize(raw["LCOT_bar"], raw["LCOT_dist"])

            norm_vals = {
                "CC": CC_norm,
                "WMT": WMT_norm,
                "CBT": CBT_norm,
                "RFT": RFT_norm,
                "LCOT": LCOT_norm,
            }

            SSM = compute_ssm_composite(norm_vals)

            row = {
                "date": d.strftime("%Y-%m-%d"),
                "snapshot": folder,
                "CC_bar": raw["CC_bar"],
                "WMT_bar": raw["WMT_bar"],
                "CBT_bar": raw["CBT_bar"],
                "RFT_bar": raw["RFT_bar"],
                "LCOT_bar": raw["LCOT_bar"],
                "CC_norm": CC_norm,
                "WMT_norm": WMT_norm,
                "CBT_norm": CBT_norm,
                "RFT_norm": RFT_norm,
                "LCOT_norm": LCOT_norm,
                "SSM": SSM,
            }

            ssm_rows.append(row)

        # --------------------------------------------
        # Save CSV
        # --------------------------------------------

        csv_path = os.path.join(os.getcwd(), OUTPUT_SNAPSHOT_CSV)

        with open(csv_path, "w", newline="", encoding="utf-8") as f:
            fieldnames = list(ssm_rows[0].keys())
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(ssm_rows)

        # --------------------------------------------
        # Save summary JSON
        # --------------------------------------------

        json_path = os.path.join(os.getcwd(), OUTPUT_SUMMARY_JSON)

        summary = {
            "project_name": PROJECT_NAME,
            "weights": SSM_WEIGHTS,
            "final_snapshot": ssm_rows[-1],
            "note": "SSM computed using exponential normalization per Eq.(12–14).",
            "output_csv": csv_path,
        }

        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(summary, f, indent=2)

        print(f"✅ Finished {PROJECT_NAME}")
        print(f"📄 CSV:  {csv_path}")
        print(f"📄 JSON: {json_path}")

    print("\n🎯 All detected projects processed.")


if __name__ == "__main__":
    main()