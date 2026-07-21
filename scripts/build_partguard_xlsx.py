import openpyxl
from openpyxl.styles import PatternFill, Font, Alignment, Border, Side
from openpyxl.utils import get_column_letter

# ── helpers ──────────────────────────────────────────────────────────────
HEADER_FILL  = PatternFill("solid", fgColor="2E5C8A")
HEADER_FONT  = Font(bold=True, color="FFFFFF", name="Arial", size=10)
ROW_ALT_FILL = PatternFill("solid", fgColor="E8F0FB")
ROW_NORM_FILL= PatternFill("solid", fgColor="FFFFFF")
BORDER_SIDE  = Side(style="thin", color="CCCCCC")
CELL_BORDER  = Border(left=BORDER_SIDE, right=BORDER_SIDE,
                      top=BORDER_SIDE,  bottom=BORDER_SIDE)

def style_wb(ws, headers, rows, col_widths=None):
    for col_idx, h in enumerate(headers, 1):
        c = ws.cell(1, col_idx, h)
        c.fill, c.font, c.alignment, c.border = HEADER_FILL, HEADER_FONT, \
            Alignment(horizontal="center", vertical="center", wrap_text=True), CELL_BORDER
    for r_idx, row in enumerate(rows, 2):
        fill = ROW_ALT_FILL if r_idx % 2 == 0 else ROW_NORM_FILL
        for col_idx, val in enumerate(row, 1):
            c = ws.cell(r_idx, col_idx, val)
            c.fill = fill
            c.border = CELL_BORDER
            c.alignment = Alignment(horizontal="center", vertical="center")
    ws.row_dimensions[1].height = 30
    if col_widths:
        for i, w in enumerate(col_widths, 1):
            ws.column_dimensions[get_column_letter(i)].width = w

# ── SEM for PartGuard V1/V2/V3 ───────────────────────────────────────────
sem_headers = ["From","To","From Snapshot","To Snapshot",
               "RI","GFR","FSS","SCR",
               "RI_norm","GFR_norm","FSS_norm","SCR_norm",
               "SEM","Added","Deleted"]
sem_rows = [
    ("2026-05-28","2026-05-29","PartGurd-V1","PartGurd-V2",
     0.00503, -486.0, 0.0000, -0.1611,
     0.0000,  0.0000, 0.0000,  1.0000,
     0.200, 1192, 6),
    ("2026-05-29","2026-05-30","PartGurd-V2","PartGurd-V3",
     0.08625, 0.0, 0.3724, -0.2900,
     1.0000, 1.0000, 0.3724,  0.0000,
     0.643, 2712, 234),
]
avg_sem = sum(r[12] for r in sem_rows) / len(sem_rows)
sem_rows.append(("","","","","","","","","","","","","=AVERAGE(M2:M3)","",""))

wb_sem = openpyxl.Workbook()
ws = wb_sem.active
ws.title = "partguard_pipeline_sem"
style_wb(ws, sem_headers, sem_rows,
         col_widths=[12,12,16,16,8,8,8,8,8,8,8,8,8,8,8])
wb_sem.save("/sessions/nice-admiring-dijkstra/mnt/MultiAgent/output/partgurd_sem_intervals.xlsx")
print(f"SEM saved  | mean SEM = {avg_sem:.4f}")

# ── SSM for PartGuard V1/V2/V3 ───────────────────────────────────────────
ssm_headers = ["Date","Snapshot",
               "CC_bar","WMT_bar","CBT_bar","RFT_bar","LCOT_bar",
               "CC_norm","WMT_norm","CBT_norm","RFT_norm","LCOT_norm",
               "SSM"]
ssm_rows = [
    ("2026-05-28","PartGurd-V1",
     2.1092, 17.0698, 2.1491, 10.1628, -10.4706,
     0.7682, 0.5226,  0.5252, 0.6344,   0.3836,
     0.4453),
    ("2026-05-29","PartGurd-V2",
     2.0550, 19.5227, 2.4174, 11.9091, 39.0571,
     0.7594, 0.5596,  0.5673, 0.6925,   0.7330,
     0.3472),
    ("2026-05-30","PartGurd-V3",
     1.8848, 21.0408, 2.3856, 13.4694, 144.3514,
     0.7292, 0.5981,  0.4237, 0.7365,   0.9771,
     0.3223),
]

wb_ssm = openpyxl.Workbook()
ws2 = wb_ssm.active
ws2.title = "partguard_pipeline_ssm"
style_wb(ws2, ssm_headers, ssm_rows,
         col_widths=[12,16,8,8,8,8,10,8,8,8,8,8,8])
wb_ssm.save("/sessions/nice-admiring-dijkstra/mnt/MultiAgent/output/partguard_ssm_snapshots.xlsx")
print(f"SSM saved  | SSM V1={ssm_rows[0][12]:.4f}, V2={ssm_rows[1][12]:.4f}, V3={ssm_rows[2][12]:.4f}")
