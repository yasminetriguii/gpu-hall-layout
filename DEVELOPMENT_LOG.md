# Development log

All work on this page was done on 24 December 2026 in AutoCAD 2023 (24.2s, educational version). Times in results/run_log.txt mark the start of each run.

## Choosing the problem

NVIDIA's data centre guide for the DGX H100 has a short chapter on rows interrupted by columns and gives two cable limits, 50 m allowed and 30 m recommended. It does not say how much the layout itself is worth. That became the question.

Four servers per rack was considered first. It needs only 40 racks, which puts everything within a few metres and makes cable length irrelevant. One server per rack, also in the guide, gives 135 racks and a floor large enough for the limits to matter.

## Setting up

Typed parentheses did not reach the remote session because the Shift key was dropped, so source was pasted instead. Comment lines pasted at the command prompt were being read as commands. Code sent to the prompt now has comments stripped, and the full commented source is written to disk separately.

One paste picked up old command history by mistake and AutoCAD ran it, opening a string of file dialogs. All were cancelled and nothing was loaded.

## Row registration

The dynamic program ran correctly the first time. Its main result was unexpected: the conventional 1800/1200 mm spacing already gives the most slots a six-row layout can hold. The plan had been to show a gain from moving rows relative to the columns. There is none at those aisle widths, and the report says so.

## Placement solver

First run stopped with a type error. AutoLISP ignores case, so a matrix called W and a list called w were the same variable. A second variable reused the built-in name pi. Both were renamed.

The first idea was to anneal all 135 racks. Splitting the problem was better: with the network racks fixed, assigning server racks is a transportation problem that can be solved exactly, so the annealing only has to move eight racks. One trial takes about 20 to 40 ms.

## Drawing and audit

The first audit of option A failed because a node counter was used before it was set. After that fix the audit total for option A matched the solver exactly, at 31,630 m.

Options B to E then stopped at the sheet stage because the layout name was already taken. The code now reuses the sheet if it exists.

## The tray through the column

The first option E drawing failed rule R07 with a gap of -400 mm. The solver placed every row tray 300 mm from the rack rear and never checked it against columns. Options A to D were unaffected because no column stands inside their rows.

The tray now slides toward the front of the rack until it clears. Option E was solved again from the start and all five drawings were rebuilt. The failed audit is still in the run log and the drawing is in docs/screenshots/05.

## Tests

Eighteen boundary tests run on the option D drawing. Most come in pairs that differ by 1 mm, so a rule with the wrong limit or the wrong inequality would show up. All verdicts were correct on the first run.

The column size check was added late, as a sanity test. It turned out to matter more than expected: 600 mm columns take the six-row layout below 135 racks.

## Comparison sheet and detail

The hall shell was first attached as an overlay, which does not show when an option is referenced into another drawing. It was changed to an attachment so the comparison sheet shows walls and columns.

The option drawings are generated from coordinates, so editing one dimension does not move anything. A small constrained detail was added to give an editable aisle bay.

## Reproducing it

OPT-D.dwg was reopened in a new session with the source loaded from disk. The audit gave the same 12 results and totals, and repeating the best search run gave the same 10,878.8 m. Every other DWG was opened once more while writing its DXF copy.
