import re
from ast import literal_eval
from math import cos, pi, sin
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.pagesizes import A3, landscape
from reportlab.pdfgen import canvas


MM = 72.0 / 25.4
PAGE_W, PAGE_H = landscape(A3)
OUT = Path(__file__).parent / "output" / "pdf" / "fan_adapter_2d_drawing_rev_c.pdf"
SOURCE = Path(__file__).with_name("fan_adapter.scad").read_text(encoding="utf-8")


def nominal(name):
    match = re.search(rf"^{re.escape(name)}\s*=\s*([^;]+);", SOURCE, re.MULTILINE)
    if not match:
        raise ValueError(f"Missing model parameter {name}")
    expression = match[1].strip()
    if "/" in expression:
        numerator, denominator = expression.split("/")
        return float(numerator) / float(denominator)
    return literal_eval(expression)


MOUTH_OUTER = nominal("mouth_outer")
MOUTH_OUTER_RADIUS = nominal("mouth_corner_radius")
WALL = nominal("wall")
MOUTH_INNER = tuple(dimension - 2 * WALL for dimension in MOUTH_OUTER)
MOUTH_INNER_RADIUS = MOUTH_OUTER_RADIUS - WALL
OVERHANG = nominal("flange_overhang")
FLANGE_OUTER = tuple(size + 2 * OVERHANG for size in MOUTH_OUTER)
COLLAR_HEIGHT = nominal("mouth_collar_height")
FLANGE_HEIGHT = nominal("flange_height")
SHOULDER_WIDTH = nominal("transition_start")[0]
TRANSITION_HEIGHT = nominal("transition_height")
SPIGOT_OD = nominal("spigot_outer_diameter") - 2 * nominal("spigot_fit_clearance")
SPIGOT_LENGTH = nominal("spigot_length")
FLOW_RADIUS = SPIGOT_OD / 2 - WALL
FORMING_RADIUS = nominal("forming_bore_diameter") / 2
FORMING_DEPTH = nominal("forming_depth")
TAPER_HEIGHT = nominal("forming_taper_height")
ENTRY_CHAMFER = nominal("entry_chamfer")
STARTER_PITCH = nominal("starter_pitch")
STARTER_DEPTH = nominal("starter_groove_depth")
Z_FLANGE = COLLAR_HEIGHT + FLANGE_HEIGHT
Z_SPIGOT = Z_FLANGE + TRANSITION_HEIGHT
OVERALL_LENGTH = Z_SPIGOT + SPIGOT_LENGTH
SOCKET_PROFILE = [
    (FLOW_RADIUS, 0),
    (FLOW_RADIUS, SPIGOT_LENGTH - FORMING_DEPTH - TAPER_HEIGHT),
    (FORMING_RADIUS, SPIGOT_LENGTH - FORMING_DEPTH),
    (FORMING_RADIUS, SPIGOT_LENGTH - ENTRY_CHAMFER),
    (FORMING_RADIUS + ENTRY_CHAMFER, SPIGOT_LENGTH),
]


def pt(value_mm):
    return value_mm * MM


def set_stroke(c, colour=colors.black, width=0.35, dash=None):
    c.setStrokeColor(colour)
    c.setLineWidth(pt(width))
    if dash:
        c.setDash(pt(dash[0]), pt(dash[1]))
    else:
        c.setDash()


def arrowhead(c, x, y, angle, size=2.2):
    wing = 0.45
    c.line(x, y, x + pt(size * cos(angle + pi - wing)),
           y + pt(size * sin(angle + pi - wing)))
    c.line(x, y, x + pt(size * cos(angle + pi + wing)),
           y + pt(size * sin(angle + pi + wing)))


def dim_h(c, x1, x2, y, ref_y, text, text_offset=2.5):
    set_stroke(c, colors.black, 0.25)
    c.line(x1, ref_y, x1, y)
    c.line(x2, ref_y, x2, y)
    c.line(x1, y, x2, y)
    arrowhead(c, x1, y, 0)
    arrowhead(c, x2, y, pi)
    c.setFillColor(colors.black)
    c.setFont("Helvetica", 8)
    c.drawCentredString((x1 + x2) / 2, y + pt(text_offset), text)


def dim_v(c, y1, y2, x, ref_x, text, text_offset=2.5):
    set_stroke(c, colors.black, 0.25)
    c.line(ref_x, y1, x, y1)
    c.line(ref_x, y2, x, y2)
    c.line(x, y1, x, y2)
    arrowhead(c, x, y1, pi / 2)
    arrowhead(c, x, y2, -pi / 2)
    c.setFillColor(colors.black)
    c.saveState()
    c.translate(x + pt(text_offset), (y1 + y2) / 2)
    c.rotate(90)
    c.setFont("Helvetica", 8)
    c.drawCentredString(0, 0, text)
    c.restoreState()


def leader(c, x1, y1, x2, y2, text, align="left"):
    set_stroke(c, colors.black, 0.25)
    c.line(x1, y1, x2, y2)
    c.line(x2, y2, x2 + pt(12 if align == "left" else -12), y2)
    c.setFillColor(colors.black)
    c.setFont("Helvetica", 8)
    if align == "left":
        c.drawString(x2 + pt(14), y2 - pt(2), text)
    else:
        c.drawRightString(x2 - pt(14), y2 - pt(2), text)


def center_mark(c, x, y, length_mm=8):
    set_stroke(c, colors.HexColor("#4d6b7a"), 0.2, (3, 2))
    half = pt(length_mm) / 2
    c.line(x - half, y, x + half, y)
    c.line(x, y - half, x, y + half)


def section_label(c, x, y, label, title):
    c.setFillColor(colors.black)
    c.setFont("Helvetica-Bold", 11)
    c.drawString(x, y, label)
    c.setFont("Helvetica", 9)
    c.drawString(x + pt(9), y, title)


def draw_inlet_view(c):
    section_label(c, pt(18), pt(261), "A", "RECTANGULAR INLET - FRONT VIEW")
    scale = 1.8
    cx, cy = pt(78), pt(187)
    ow, od = pt(MOUTH_OUTER[0] * scale), pt(MOUTH_OUTER[1] * scale)
    iw, id_ = pt(MOUTH_INNER[0] * scale), pt(MOUTH_INNER[1] * scale)

    set_stroke(c, colors.black, 0.55)
    c.setFillColor(colors.white)
    c.roundRect(cx - ow / 2, cy - od / 2, ow, od, pt(MOUTH_OUTER_RADIUS * scale), fill=1, stroke=1)
    set_stroke(c, colors.HexColor("#1f4e5f"), 0.45)
    c.roundRect(cx - iw / 2, cy - id_ / 2, iw, id_, pt(MOUTH_INNER_RADIUS * scale), fill=0, stroke=1)
    center_mark(c, cx, cy, 60)

    dim_h(c, cx - ow / 2, cx + ow / 2, cy + od / 2 + pt(13), cy + od / 2,
          f"{MOUTH_OUTER[0]:g}")
    dim_h(c, cx - iw / 2, cx + iw / 2, cy - od / 2 - pt(13), cy - id_ / 2,
          f"{MOUTH_INNER[0]:g}")
    dim_v(c, cy - od / 2, cy + od / 2, cx - ow / 2 - pt(13), cx - ow / 2,
          f"{MOUTH_OUTER[1]:g}")
    dim_v(c, cy - id_ / 2, cy + id_ / 2, cx + ow / 2 + pt(13), cx + iw / 2,
          f"{MOUTH_INNER[1]:g}")

    leader(c, cx - ow / 2 + pt(3.2), cy + od / 2 - pt(1.0),
           cx - ow / 2 - pt(6), cy + od / 2 + pt(24), f"4x R{MOUTH_OUTER_RADIUS:g} OUTER")
    leader(c, cx + iw / 2 - pt(1.3), cy + id_ / 2 - pt(1.3),
           cx + ow / 2 + pt(8), cy + od / 2 + pt(24), f"4x R{MOUTH_INNER_RADIUS:g} INNER")
    leader(c, cx + (ow + iw) / 4, cy - pt(13),
           cx + ow / 2 + pt(25), cy - pt(24), f"WALL {WALL:g}")

    c.setFont("Helvetica", 8)
    c.setFillColor(colors.HexColor("#333333"))
    c.drawCentredString(cx, cy - od / 2 - pt(27), "Critical fit interface - all dimensions in mm")


def section_walls(c, x0, base_y, scale, outside, inside):
    for sign in (-1, 1):
        coordinates = [(x0 + sign * pt(radius * scale), base_y + pt(z * scale))
                       for radius, z in outside + inside[::-1]]
        path = c.beginPath()
        path.moveTo(*coordinates[0])
        for point in coordinates[1:]:
            path.lineTo(*point)
        path.close()
        c.setFillColor(colors.HexColor("#e8edf0"))
        set_stroke(c, colors.black, 0.55)
        c.drawPath(path, fill=1, stroke=1)


def draw_side_view(c):
    section_label(c, pt(148), pt(261), "B", "LONGITUDINAL SECTION - SIDE VIEW")
    scale = 1.9
    x0, base_y = pt(215), pt(105)
    mouth_half = MOUTH_OUTER[0] / 2
    flange_half = FLANGE_OUTER[0] / 2
    shoulder_half = SHOULDER_WIDTH / 2
    spigot_half = SPIGOT_OD / 2
    collar_inner_half = max(shoulder_half, (mouth_half + shoulder_half) / 2) - WALL
    outside = [(mouth_half, 0), (mouth_half, COLLAR_HEIGHT),
               (flange_half, COLLAR_HEIGHT), (flange_half, Z_FLANGE),
               (shoulder_half, Z_FLANGE), (spigot_half, Z_SPIGOT),
               (spigot_half, OVERALL_LENGTH)]
    inside = [(MOUTH_INNER[0] / 2, 0), (collar_inner_half, COLLAR_HEIGHT),
              (shoulder_half - WALL, Z_FLANGE)]
    inside += [(radius, Z_SPIGOT + z) for radius, z in SOCKET_PROFILE]
    section_walls(c, x0, base_y, scale, outside, inside)

    def y(z):
        return base_y + pt(z * scale)

    set_stroke(c, colors.HexColor("#4d6b7a"), 0.2, (3, 2))
    c.line(x0, base_y - pt(4), x0, y(OVERALL_LENGTH) + pt(5))
    chain_x = pt(281)
    levels = (0, COLLAR_HEIGHT, Z_FLANGE, Z_SPIGOT, OVERALL_LENGTH)
    for lower, upper in zip(levels, levels[1:]):
        dim_v(c, y(lower), y(upper), chain_x, x0 + pt(flange_half * scale), f"{upper - lower:g}")
    dim_v(c, base_y, y(OVERALL_LENGTH), pt(294), chain_x, f"{OVERALL_LENGTH:g}")
    c.setFont("Helvetica", 8)
    c.setFillColor(colors.HexColor("#333333"))
    c.drawCentredString(x0, base_y - pt(16),
                        f"FLANGE {FLANGE_OUTER[0]:g} x {FLANGE_OUTER[1]:g}, CORNERS R{MOUTH_OUTER_RADIUS + OVERHANG:g}")
    c.drawCentredString(x0, base_y - pt(22), f"{OVERHANG:g} OVERHANG ALL AROUND")
    c.drawCentredString(x0, base_y - pt(28), "Socket detail in view D")


def draw_outlet_view(c):
    section_label(c, pt(305), pt(261), "C", "ROUND SPIGOT - END VIEW")
    scale = 1.8
    cx, cy = pt(355), pt(200)
    entrance_diameter = 2 * (FORMING_RADIUS + ENTRY_CHAMFER)
    ro, ri = pt(SPIGOT_OD * scale / 2), pt(entrance_diameter * scale / 2)
    set_stroke(c, colors.black, 0.55)
    c.setFillColor(colors.HexColor("#e8edf0"))
    c.circle(cx, cy, ro, fill=1, stroke=1)
    c.setFillColor(colors.white)
    set_stroke(c, colors.HexColor("#1f4e5f"), 0.45)
    c.circle(cx, cy, ri, fill=1, stroke=1)
    center_mark(c, cx, cy, 45)
    dim_h(c, cx - ro, cx + ro, cy + ro + pt(10), cy, f"Ø{SPIGOT_OD:g} OUTER")
    dim_h(c, cx - ri, cx + ri, cy - ro - pt(10), cy, f"Ø{entrance_diameter:g} ENTRY")


def draw_socket_detail(c):
    section_label(c, pt(305), pt(144), "D", "WARM-FORMING SOCKET - SECTION")
    scale = 2.4
    x0, base_y = pt(351), pt(78)
    section_walls(c, x0, base_y, scale, [(SPIGOT_OD / 2, 0), (SPIGOT_OD / 2, SPIGOT_LENGTH)],
                  SOCKET_PROFILE)
    top_y = base_y + pt(SPIGOT_LENGTH * scale)
    bore_half = pt(FORMING_RADIUS * scale)
    dim_h(c, x0 - bore_half, x0 + bore_half, base_y + pt(16), base_y + pt(16),
          f"Ø{2 * FORMING_RADIUS:g} FORMING BORE")
    dim_v(c, top_y - pt(FORMING_DEPTH * scale), top_y, pt(402), x0 + pt(SPIGOT_OD / 2 * scale),
          f"{FORMING_DEPTH:g}")
    c.setFont("Helvetica", 8)
    c.setFillColor(colors.HexColor("#333333"))
    for i, line in enumerate((f"{ENTRY_CHAMFER:g} x 45° entry chamfer",
                              f"Right-hand starter groove, {STARTER_PITCH:.3f} pitch",
                              f"{STARTER_DEPTH:g} radial groove depth. Groove omitted from section.")):
        c.drawString(pt(305), pt(69 - i * 5), line)


def draw_footer(c):
    left = pt(18)
    y = pt(25)
    set_stroke(c, colors.HexColor("#444444"), 0.25)
    c.line(left, pt(46), PAGE_W - pt(18), pt(46))
    c.setFillColor(colors.HexColor("#333333"))
    c.setFont("Helvetica", 7.5)
    notes = [
        "Dimensions in mm. Do not scale drawing.",
        f"Rectangular inlet outer size {MOUTH_OUTER[0]:g} x {MOUTH_OUTER[1]:g}, "
        f"opening {MOUTH_INNER[0]:g} x {MOUTH_INNER[1]:g}, nominal wall {WALL:g}.",
        "Fit prototype based on fan_adapter.scad. Verify mating parts and physical fit before final production.",
        "Print with the rectangular inlet on the build plate and the socket upward. Inspect the flange overhang.",
    ]
    for index, note in enumerate(notes):
        c.drawString(left, y + pt(4.5 * (3 - index)), note)

    box_x = PAGE_W - pt(142)
    box_y = pt(12)
    box_w = pt(124)
    box_h = pt(30)
    set_stroke(c, colors.black, 0.35)
    c.rect(box_x, box_y, box_w, box_h, fill=0, stroke=1)
    c.line(box_x + pt(76), box_y, box_x + pt(76), box_y + box_h)
    c.line(box_x, box_y + pt(15), box_x + box_w, box_y + pt(15))
    c.setFont("Helvetica-Bold", 8.5)
    c.drawString(box_x + pt(4), box_y + pt(20), "FAN ADAPTER")
    c.setFont("Helvetica", 7)
    c.drawString(box_x + pt(4), box_y + pt(10), "2D DIMENSIONED DRAWING")
    c.drawString(box_x + pt(80), box_y + pt(20), "DWG FA-2D-001")
    c.drawString(box_x + pt(80), box_y + pt(10), "REV C  2026-12-12")
    c.drawString(box_x + pt(80), box_y + pt(2), "A3  |  NTS  |  mm")


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    c = canvas.Canvas(str(OUT), pagesize=landscape(A3), pageCompression=1)
    c.setTitle("Fan Adapter 2D Dimensioned Drawing")
    c.setAuthor("OpenSCAD fan_adapter project")

    # Border and drawing header.
    set_stroke(c, colors.black, 0.45)
    c.rect(pt(10), pt(10), PAGE_W - pt(20), PAGE_H - pt(20), fill=0, stroke=1)
    c.setFont("Helvetica-Bold", 16)
    c.drawString(pt(18), PAGE_H - pt(21), "FAN ADAPTER - 2D DIMENSIONED DRAWING")
    c.setFont("Helvetica", 8)
    c.drawRightString(PAGE_W - pt(18), PAGE_H - pt(20), "Orthographic views | Dimensions in mm | Do not scale")

    draw_inlet_view(c)
    draw_side_view(c)
    draw_outlet_view(c)
    draw_socket_detail(c)
    draw_footer(c)
    c.showPage()
    c.save()
    print(OUT)


if __name__ == "__main__":
    main()
