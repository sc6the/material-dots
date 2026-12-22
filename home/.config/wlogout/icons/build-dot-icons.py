#!/usr/bin/env python3
"""Turn 11x11 dot grids into symbolic SVGs that GTK recolours with the theme."""
from pathlib import Path

ICONS = {
"lock": """
...#####...
..##...##..
..#.....#..
..#.....#..
###########
###########
####...####
#####.#####
#####.#####
###########
.#########.""",
"logout": """
#######....
#.....#....
#..........
#......#...
#......##..
#...#######
#......##..
#......#...
#..........
#.....#....
#######....""",
"suspend": """
...##..####
..##.....#.
.##.....#..
.##....####
##.........
##.........
###........
.###.....##
.#########.
..#######..
....###....""",
"hibernate": """
.....#.....
...#.#.#...
.#..###..#.
..#..#..#..
.#.#.#.#.#.
#####.#####
.#.#.#.#.#.
..#..#..#..
.#..###..#.
...#.#.#...
.....#.....""",
"reboot": """
...#####..#
..##...##.#
.##.....###
.#.....####
##.........
##.........
##.......##
.#.......#.
.##.....##.
..##...##..
...#####...""",
"shutdown": """
.....#.....
..#..#..#..
.##..#..##.
##...#...##
#....#....#
#....#....#
#.........#
##.......##
.##.....##.
..##...##..
...#####...""",
}
PITCH, R = 4, 1.9
here = Path(__file__).parent
for name, art in ICONS.items():
    rows = art.strip("\n").split("\n")
    assert len(rows) == 11 and all(len(row) == 11 for row in rows), name
    dots = "".join(f"M{x*PITCH+2-R:.1f} {y*PITCH+2}a{R} {R} 0 1 0 {2*R} 0a{R} {R} 0 1 0 {-2*R} 0z"
                   for y, row in enumerate(rows) for x, dot in enumerate(row) if dot == "#")
    (here / f"dot-{name}-symbolic.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44"><path fill="#bebebe" d="{dots}"/></svg>\n')
