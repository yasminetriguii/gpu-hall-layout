# Data dictionary

All lengths in the source and drawings are millimetres. Cable lengths in the results are metres.

## Parameters

| Name in source | Value | Meaning | Basis |
|---|---|---|---|
| HX, HY | 24000, 18000 | Hall interior | Synthetic |
| COLX, COLY, CS | 6000/12000/18000, 6000/12000, 500 | Column centres and side | Synthetic |
| RW, RD | 800, 1200 | Rack footprint | Recommended cabinet in the NVIDIA design guide [1] |
| FZ | 1220 | Clear depth at rack front | 48 in recommended cold aisle [1], rounded up from 1219.2 |
| RZ, PASS | 915 | Clear depth at rack rear, passage beside columns | 36 in minimum aisle [1], rounded up from 914.4 |
| GAP | 50 | Rack to column gap | Assumed installation tolerance |
| XL, XR | 1200, 22800 | Row extents, giving 1200 end aisles | Assumed |
| CAPS | 32, 32, 32, 31 | DGX racks per scalable unit | 127 nodes for four units [1], one system per rack |
| W1 | 8 | Compute fabric links per node to its leaf rack | Rail-optimised fabric [1] |
| W2 | 64 | Cables per leaf rack and spine rack pair | 1024 spine-leaf cables [1] over 16 pairs |
| ZT | 2900 | Tray height | Assumed |
| ZB | 100 | Bottom of rack unit 1 | Assumed |
| RU | 44.45 | Rack unit | EIA-310 |
| DRESS | 2000 | Dressing and service loop per cable | Assumed |
| DLIM, PEN | 23.9 m, 10 m | Tray distance that gives about a 30 m link, and the search penalty beyond it | Derived |
| TW, TH | 300, 100 | Usable tray section | Assumed |
| CDIA | 3.0 | Fibre diameter | NVIDIA MFP7E10 specification [2] |
| TRGAP | 50 | Tray edge to column | Assumed |
| SKU | 3, 5, 7, 10, 15, 20, 25, 30, 35, 40, 50 m | Lengths that can be bought | NVIDIA MFP7E10 part list [2] |

One DGX system per rack is one of the three densities NVIDIA lists (10.2 kW per rack) [1]. It suits an older air-cooled room and makes the floor plan large enough for cable length to matter.

## Cable length

A DGX to leaf cable is the tray route, plus the drop from the tray to a DGX in rack units 3 to 10 (mid-height 366.7 mm), plus the drop to leaf switch k in rack unit 29 + k, plus 2 m. Averaged over the eight switches the fixed part is 5.866 m. A leaf to spine cable has a fixed part of 4.755 m on average. Over 1016 and 1024 cables the fixed parts add to 10,829.6 m, which is the constant difference between tray length and installed length in every option.

Tray fill is N x (pi/4) x CDIA^2 / (TW x TH), the formula in the NVIDIA networking chapter [1], with a limit of 50%.

## Audit rules

| Rule | Check | Limit |
|---|---|---|
| R01 | Rack to column gap | at least 50 mm |
| R02 | Rack to rack overlap | none |
| R03 | Clear depth in front of every rack | at least 1220 mm |
| R04 | Clear depth behind every rack | at least 915 mm |
| R05 | Passage beside a column standing in an aisle | at least 915 mm on one side |
| R06 | Rows facing the back of another row, or skewed racks | none |
| R07 | Tray edge to column | at least 50 mm |
| R08 | Rack with no tray above it | none |
| R09 | DGX racks per unit, four leaf and four spine racks | 32/32/32/31 |
| R10 | Longest DGX to leaf cable | 50 m maximum |
| R11 | DGX to leaf cables over 30 m | none (NVIDIA recommendation) |
| R12 | Fill of the busiest tray section | 50% maximum |

## Layers

| Layer | Contents |
|---|---|
| A-WALL, A-DOOR | Walls, door |
| S-COLS, S-GRID | Columns, structural grid |
| E-RACK-DGX, E-RACK-NET, E-RACK-SPARE | Rack blocks by role |
| E-TRAY | Tray centrelines, read by the audit |
| E-TRAY-EDGE | Tray outline |
| A-AISL-COLD, A-AISL-HOT | Aisle shading |
| A-SECT | Section linework |
| A-ANNO-DIMS, A-ANNO-TEXT, A-ANNO-TTLB | Dimensions, text, title block |
| X-SHELL | External reference to SHELL |
| A-VPRT | Viewports |

Rack blocks carry the attributes ID, SU, ROLE (DGX, LEAF, SPINE, SPARE) and NODES. The insertion angle gives the facing: 0 faces north, 180 degrees faces south.

## Result files

| File | Columns |
|---|---|
| summary.csv | option, slots, tray_m, installed_m, purchased_m, longest_dgx_m, over_30m, peak_fill_pct |
| audit.csv | option, rule, description, measured, limit, result |
| links.csv | option, from, to, cables, tray_m, sku_m (stocked length for the last cable in the group) |
| racks.csv | option, id, su, role, x_mm, y_mm (lower left corner), facing (1 north, -1 south) |
| solutions.lsp | Per option: rows, cross tray positions, tray total, network rack slots, slots per unit |
| run_log.txt | Everything printed during the work, in order, including the failed option E audit |

[1] and [2] are the NVIDIA documents listed in the README.
