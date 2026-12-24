;; Loads every module in order. Edit the folder below, then drag this file into an AutoCAD 2023 drawing window.
;; Folders src, dwg and out must exist under it. Full run: (c:REGRUN) (c:STUDY) (mkshell) (c:ALL) (c:TESTS) (c:SENS) (mkcompare *MET*) (mkdetail)
(vl-load-com)
(setq *P* "H:/gpu-hall-layout/")
(foreach f '("registration" "placement" "study" "draw" "audit" "build" "tests" "compare" "detail") (load (strcat *P* "src/" f ".lsp")))
(princ "\nGPU hall layout modules loaded")
(princ)
