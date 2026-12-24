# Fitting a 127-node GPU cluster around structural columns

A four scalable unit DGX H100 SuperPOD needs 127 GPU servers and eight network racks. This project fits it into an existing 24 m x 18 m hall that has six structural columns in the way, inside AutoCAD 2023. The rack placement, cable routing, drawing production and rule checking are all written in AutoLISP and run in the drawing itself.

The question: **how much of the InfiniBand cable in a GPU hall is set by where the racks and trays go, and can a layout stay inside service clearances and cable length limits when columns take rack positions away?**

![Option D sheet](docs/screenshots/08-option-d-reopened.png)

## Result

Options A to D use the same hall, the same six rows, the same 1800 mm cold and 1200 mm hot aisles and the same rack count. Only the rack roles and the tray positions change. Option E tightens the aisles to fit a seventh row.

| Option | Layout | Rack slots | Installed cable, m | Purchased cable, m | Longest DGX to leaf, m | Cables over 30 m | Audit |
|---|---|---|---|---|---|---|---|
| A | Units in reading order, network racks at the end of each block | 142 | 42,460 | 48,147 | 33.97 | 111 | fails R11 |
| B | Same, network racks at mid-block | 142 | 39,644 | 44,361 | 32.17 | 60 | fails R11 |
| C | Optimised rack roles, trays unchanged | 142 | 28,913 | 34,186 | 29.82 | 0 | 12 of 12 |
| D | Optimised rack roles and cross trays | 142 | 21,708 | 25,927 | 21.67 | 0 | 12 of 12 |
| E | Seven rows, 1400 cold and 950 hot, optimised | 174 | 20,483 | 24,970 | 17.07 | 0 | 12 of 12 |

Option D uses 48.9% less installed cable than the baseline with no change to the aisles. NVIDIA allows 50 m on these multimode links and recommends 30 m [1], so option A is legal but outside the recommendation on 111 cables.

Three other findings are worth knowing before trusting the headline:

* Moving the cross trays alone, with rule-of-thumb rack roles, cuts tray length by 27.5%. Optimising the roles alone cuts it by 42.8%. Doing both gives 65.6%.
* Aisle width does not trade smoothly against capacity. With 1200 mm hot aisles the hall holds 142 racks up to an 1800 mm cold aisle and 125 at 1900 mm. The cluster needs 135.
* The six-row layout depends on column size. With 600 mm columns instead of 500 mm it drops to 125 slots and no longer fits.

![Results and cable chart](docs/screenshots/10-comparison-results-chart.png)
![Capacity chart](docs/screenshots/11-capacity-against-aisle-width.png)

## How it works

```mermaid
flowchart LR
  A[Hall, columns, rules] --> B[Row registration<br/>exact dynamic program]
  B --> C[Rack slots and trays]
  C --> D[Placement search<br/>annealing over 8 network racks]
  D --> E[Exact rack assignment<br/>cycle cancelling]
  E --> D
  D --> F[Draw option DWG<br/>xref, blocks, attributes, dimensions]
  F --> G[Audit reads the DWG back<br/>12 rules, Dijkstra routing]
  G --> H[Sheet, CSV, PDF]
```

The audit shares no data with the solver. It reads rack blocks, attributes, tray lines and column outlines from the finished drawing and routes every cable again on a graph built from those tray lines. The two totals agree on all five options to the 0.1 m that both print.

That separation found a real defect. The first version of option E passed the solver but failed audit rule R07 because a row tray ran straight through a column line. The tray rule was changed to slide the tray toward the front of the rack until it clears, which is what NVIDIA suggests for a column in a row [1], and option E was solved again.

## Repository

| Path | Contents |
|---|---|
| src/ | AutoLISP source. load.lsp loads the rest |
| drawings/ | AutoCAD 2018 format DXF exports of the hall shell, options A, D and E, and the constrained detail |
| results/ | Run log, solver output, audit results, link schedule, rack schedule, summary |
| docs/DATA_DICTIONARY.md | Units, parameters and their sources, layer standard, file columns |
| docs/screenshots/ | Captures from the working session, with captions |
| DEVELOPMENT_LOG.md | Decisions, failures and fixes in order |

## Opening the drawings

The option drawings reference the hall as SHELL.dwg. Open drawings/SHELL.dxf first and save it as SHELL.dwg in the same folder, then open an option and reload the reference if the walls are missing. The A1 layout is on the SHEET-A1 tab. Options B and C are not exported here; both are rebuilt by the steps below.

## Running it

Built and tested in AutoCAD 2023 (24.2s) on Windows. It uses only AutoLISP and the ActiveX functions that ship with AutoCAD. AutoCAD LT 2023 does not run AutoLISP.

1. Create a project folder with src, dwg and out inside it, and copy src from this repository.
2. Set the folder path in src/load.lsp.
3. Start a drawing from acadiso.dwt and drag src/load.lsp into it. AutoCAD asks before loading unsigned files from an untrusted folder; choose Load Once for each.
4. Run these in order at the command line:

```
(c:REGRUN)   ; row registration table, about 6 s
(c:STUDY)    ; options A to E, about 12 minutes
(mkshell)    ; hall shell drawing
(c:ALL)      ; draws, audits and saves options A to E
(mkopt "D")  ; leave option D open for the tests
(c:TESTS)    ; 18 boundary tests
(c:SENS)     ; column size sensitivity
(mkcompare *MET*) ; comparison sheet
(mkdetail)   ; constrained aisle detail, run after mkcompare
```

Seeds are fixed. Repeating the best option D run in a new session gave the same total, 10,878.8 m, and the same eight network rack positions. To skip the search, copy results/solutions.lsp to out/ and start at mkshell.

## Tests

| Check | Outcome |
|---|---|
| Boundary tests: parts moved 1 mm either side of a limit, racks turned or deleted, trays removed | 18 of 18 verdicts correct |
| Rack swaps between units or with an empty slot, options C, D and E | none of 24,875 lowers the total |
| Row registration on a 25 mm grid instead of 50 mm | same slot counts |
| Option D reopened in a new session and audited with source loaded from disk | 12 of 12, same totals |
| Aisle detail, COLD constraint edited from 1800 to 1400 and back | rack moved 400 mm and returned |

## Limits of the study

The hall, column grid, tray height, ceiling height and slack allowance are assumed, and are marked as such in the data dictionary. Nothing here has been measured on site.

Only geometry and cable length are assessed. Airflow, cooling capacity, power distribution, floor loading, seismic bracing, fire code and accessibility are not. Option E packs the same load into tighter aisles, and its 950 mm hot aisles would need an airflow study before anyone chose it.

The search does not prove optimality. For fixed network racks the compute rack assignment is exact, but the positions of the eight network racks come from simulated annealing. The available lower bound for option D is 5,440.8 m against 10,878.8 m found, and that bound is loose because it lets every unit have the best spot in the hall.

Shorter cables come from pulling the network racks together, which also puts them in one area. A design team would weigh that against keeping a single leak or power fault away from all four leaf racks. The model has no term for it.

Storage, management and UFM cabling are left out. The split of leaf switches in one rack and spine switches in the other rack of each unit is an assumption.

## Next steps

Add a separation rule between network racks and report what it costs in cable. Allow three cross trays. Replace the synthetic hall with a surveyed one by drawing it on the same layers in SHELL.dwg; the audit already reads columns from there, and the solver would need its column list filled from the drawing.

## References

1. NVIDIA, "DGX SuperPOD Data Center Design Featuring NVIDIA DGX H100 Systems," [Interrupted Rack Layouts](https://docs.nvidia.com/dgx-superpod/design-guides/dgx-superpod-data-center-design-h100/latest/layouts.html), [Planning](https://docs.nvidia.com/dgx-superpod/design-guides/dgx-superpod-data-center-design-h100/latest/planning.html), [Infrastructure](https://docs.nvidia.com/dgx-superpod/design-guides/dgx-superpod-data-center-design-h100/latest/infrastructure.html), [Networking](https://docs.nvidia.com/dgx-superpod/design-guides/dgx-superpod-data-center-design-h100/latest/networking.html), [Cooling](https://docs.nvidia.com/dgx-superpod/design-guides/dgx-superpod-data-center-design-h100/latest/cooling.html).
2. NVIDIA, "[MFP7E10-Nxxx Optical Multimode Fiber Cable](https://docs.nvidia.com/networking/display/mfp7e10nxxx/ordering+information)," stocked lengths and cable diameter.
3. I. Fujiwara et al., "[Cabinet Layout Optimization of Supercomputer Topologies for Shorter Cable Length](https://researchmap.jp/ikki/published_papers/3957357/attachment_file.pdf)."
4. "[Optimized placement design of network and infrastructure components](https://patents.google.com/patent/US9946832)," US Patent 9,946,832.

Code is under the MIT License. NVIDIA documents are linked, not copied.
