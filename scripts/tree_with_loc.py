import os

# =====================
# 설정
# =====================
EXCLUDED_DIRS = {".git", ".idea", ".vscode", "__pycache__"}
SWIFT_EXTENSION = ".swift"

OUTPUT_FILE = "/Users/obiedaananbeh/Documents/Claude/Projects/MultiAgent/LOC/PartGuard-V3_project_tree_loc.txt"


# =====================
# 출력 헬퍼
# =====================
class Writer:
    def __init__(self, filepath):
        self.f = open(filepath, "w", encoding="utf-8")

    def write(self, text):
        print(text)
        self.f.write(text + "\n")

    def close(self):
        self.f.close()


# =====================
# Swift LOC 계산
# =====================
def count_swift_lines(path):
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return sum(1 for _ in f)
    except Exception:
        return 0


# =====================
# 1️⃣ PASS: 디렉터리별 Swift LOC 계산
# =====================
def compute_loc_map(root):
    loc_map = {}

    def dfs(path):
        total = 0
        try:
            entries = [
                e for e in os.listdir(path)
                if e not in EXCLUDED_DIRS and not e.startswith(".")
            ]
        except PermissionError:
            loc_map[path] = 0
            return 0

        for e in entries:
            full = os.path.join(path, e)

            if os.path.isdir(full):
                total += dfs(full)
            else:
                if e.endswith(SWIFT_EXTENSION):
                    total += count_swift_lines(full)

        loc_map[path] = total
        return total

    dfs(root)
    return loc_map


# =====================
# 2️⃣ PASS: 트리 출력
# =====================
def print_tree(path, loc_map, writer, prefix="", is_last=True):
    name = os.path.basename(path)
    connector = "└── " if is_last else "├── "

    writer.write(f"{prefix}{connector}{name}/  [Swift LOC: {loc_map[path]}]")

    child_prefix = prefix + ("    " if is_last else "│   ")

    try:
        entries = [
            e for e in sorted(os.listdir(path))
            if e not in EXCLUDED_DIRS and not e.startswith(".")
        ]
    except PermissionError:
        return

    for i, e in enumerate(entries):
        full = os.path.join(path, e)
        last = (i == len(entries) - 1)

        branch = "└── " if last else "├── "

        if os.path.isdir(full):
            print_tree(full, loc_map, writer, child_prefix, last)
        else:
            if e.endswith(SWIFT_EXTENSION):
                lines = count_swift_lines(full)
                writer.write(
                    f"{child_prefix}{branch}{e} ({lines} lines)"
                )
            else:
                # non-swift file
                writer.write(
                    f"{child_prefix}{branch}{e}"
                )


# =====================
# 메인
# =====================
if __name__ == "__main__":

    ROOT_DIR = "/Users/obiedaananbeh/Documents/Claude/Projects/MultiAgent/PartGurd-V3"

    writer = Writer(OUTPUT_FILE)

    loc_map = compute_loc_map(ROOT_DIR)

    # 루트 출력
    writer.write(f"{ROOT_DIR}/  [Swift LOC: {loc_map[ROOT_DIR]}]")

    entries = [
        e for e in sorted(os.listdir(ROOT_DIR))
        if e not in EXCLUDED_DIRS and not e.startswith(".")
    ]

    for i, e in enumerate(entries):
        full = os.path.join(ROOT_DIR, e)
        last = (i == len(entries) - 1)

        branch = "└── " if last else "├── "

        if os.path.isdir(full):
            print_tree(full, loc_map, writer, "", last)
        else:
            writer.write(f"{branch}{e}")

    writer.close()