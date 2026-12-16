import os
from pathlib import Path
import re
import subprocess
import sys
import time

terminal = sys.stdout
interactive = terminal.isatty() and os.environ.get("TERM") not in (None, "dumb")
color = interactive and "NO_COLOR" not in os.environ
result = subprocess.run(
    ["fastfetch", "--pipe", "false" if color else "true"],
    stdout=subprocess.PIPE,
    text=True,
)
ansi = re.compile(r"(\x1b\[[0-?]*[ -/]*[@-~])")
output = "".join(
    part if index % 2 else part.lower()
    for index, part in enumerate(ansi.split(result.stdout))
)
if not interactive:
    output = ansi.sub("", output)
if result.returncode or not interactive:
    terminal.write(output)
    sys.exit(result.returncode)

logo = Path(__file__).with_name("wave.txt")
rows = [re.split(r"\$([12])", line)[1:] for line in logo.read_text().splitlines()]
width = max(sum(len(text) for text in row[1::2]) for row in rows)
viewport = os.get_terminal_size(terminal.fileno())
plain_output = ansi.sub("", output)
visible_width = max(map(len, plain_output.splitlines()), default=0)
output_rows = plain_output.count("\n")
if viewport.columns < visible_width + 8 or viewport.lines <= output_rows or not plain_output.endswith("\n"):
    terminal.write(output)
    sys.exit(0)

grid_color = "\x1b[90m" if color else ""
wave_color = "\x1b[97m" if color else ""
reset_color = "\x1b[0m" if color else ""

def logo_frame(reveal_column):
    frame = []
    for y, row in enumerate(rows):
        cells = []
        for shade, text in zip(row[::2], row[1::2]):
            for char in text:
                x = len(cells)
                if shade == "2" and x > reveal_column:
                    char = "+" if y % 3 == 0 and x % 5 == 0 else (
                        "-" if y % 3 == 0 else "|" if x % 5 == 0 else " "
                    )
                    cells.append(grid_color + char)
                else:
                    cells.append((wave_color if shade == "2" else grid_color) + char)
        frame.append("".join(cells) + reset_color)
    return "\r\x1b[1B".join(frame)

def draw(frame):
    terminal.write(f"\x1b7\x1b[{output_rows}A\r{frame}\x1b8")
    terminal.flush()

terminal.write(output)
try:
    for column in range(-1, width, 3):
        draw(logo_frame(column))
        time.sleep(0.055)
except KeyboardInterrupt:
    pass
finally:
    draw(logo_frame(width))
