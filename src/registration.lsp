;; Design rules and row registration against the structural grid.
;; Units: mm. Hall geometry is synthetic; rule sources are listed in docs/DATA_DICTIONARY.md
(vl-load-com)
(if (null *P*) (setq *P* "H:/gpu-hall-layout/")) ; project folder, set *P* before loading to use another one
(setq HX 24000. HY 18000.                 ; hall interior (synthetic)
      COLX '(6000. 12000. 18000.) COLY '(6000. 12000.) CS 500. ; columns (synthetic)
      RW 800. RD 1200.                    ; rack footprint, NVIDIA recommended cabinet
      GAP 50.                             ; installation tolerance to a column (assumed)
      FZ 1220. RZ 915. PASS 915.          ; 48 in cold side, 36 in minimum aisle, rounded up
      XL 1200. XR 22800.                  ; row extents, leaves 1200 end aisles (assumed)
      NEED 135 YSTEP 50.)                 ; 127 DGX racks + 8 network racks
(defun lg (s / f) (setq f (open (strcat *P* "out/log.txt") "a")) (write-line s f) (close f) (princ (strcat "\n" s)))
(defun n2 (x) (rtos x 2 2))
;; x-intervals a row may not use. y = lower edge, o = +1 front faces +Y, -1 front faces -Y
(defun blocked (y o / yt z0 z1 b g cy c0 c1)
  (setq yt (+ y RD))
  (if (> o 0) (setq z0 (- y RZ) z1 (+ yt FZ)) (setq z0 (- y FZ) z1 (+ yt RZ)))
  (foreach cy COLY
    (setq c0 (- cy (/ CS 2)) c1 (+ cy (/ CS 2))
          g (cond ((and (< c0 (+ yt GAP)) (> c1 (- y GAP))) GAP)
                  ((and (< c0 z1) (> c1 z0)) 0.)))
    (if g (setq b (append b (mapcar '(lambda (x) (list (- x (/ CS 2) g) (+ x (/ CS 2) g))) COLX)))))
  b)
(defun pack-grid (b x0 / x r)
  (setq x x0)
  (while (<= (+ x RW) (+ XR 0.01))
    (if (vl-every '(lambda (k) (or (<= (+ x RW) (car k)) (>= x (cadr k)))) b) (setq r (cons x r)))
    (setq x (+ x RW)))
  (reverse r))
(defun pack-seg (b / cur r k)
  (setq cur XL)
  (foreach k (append b (list (list XR XR)))
    (while (<= (+ cur RW) (+ (car k) 0.01)) (setq r (cons cur r) cur (+ cur RW)))
    (setq cur (max cur (cadr k))))
  (reverse r))
;; a person or lift must be able to get past any column standing in an aisle [ya,yb]
(defun passok (ya yb / ok cy c0 c1)
  (setq ok T)
  (foreach cy COLY
    (setq c0 (- cy (/ CS 2)) c1 (+ cy (/ CS 2)))
    (if (and (> c1 ya) (< c0 yb) (< (max (- c0 ya) (- yb c1)) PASS)) (setq ok nil)))
  ok)
;; Exact dynamic program over (y, facing). Rows alternate facing so aisles stay hot or cold.
;; Returns (slots rows) maximising usable rack slots for minimum cold aisle C and hot aisle H.
(defun regdp (C H / y o st s n v bk best tot path)
  (setq y 0. st nil)
  (while (<= y (- HY RD))
    (foreach o '(1 -1)
      (setq n (length (pack-seg (blocked y o))) v nil bk nil)
      (if (and (>= y (if (< o 0) C H)) (passok 0. y)) (setq v (- n 0.01)))
      (foreach s st
        (if (and (= (cadr s) (- o)) (>= (- y (car s) RD) (if (> (cadr s) 0) C H))
                 (or (null v) (> (+ (caddr s) n -0.01) (+ v 1e-6)))
                 (passok (+ (car s) RD) y))
          (setq v (+ (caddr s) n -0.01) bk s)))
      (if v (setq st (cons (list y o v bk) st))))
    (setq y (+ y YSTEP)))
  (foreach s st
    (if (and (>= (- HY (car s) RD) (if (> (cadr s) 0) C H)) (passok (+ (car s) RD) HY)
             (or (null best) (> (caddr s) (caddr best)))) (setq best s)))
  (setq s best)
  (while s (setq path (cons (list (car s) (cadr s)) path) s (cadddr s)))
  (list (apply '+ (mapcar '(lambda (r) (length (pack-seg (blocked (car r) (cadr r))))) path)) path))
(setq BASEROWS '((1800. -1) (4200. 1) (7200. -1) (9600. 1) (12600. -1) (15000. 1))) ; 1800 cold / 1200 hot
(defun rowslots (rows grid) (mapcar '(lambda (r) (if grid (pack-grid (blocked (car r) (cadr r)) XL) (pack-seg (blocked (car r) (cadr r))))) rows))
(defun c:REGRUN (/ s c h r t0)
  (lg (strcat "# registration " (rtos (getvar "CDATE") 2 6)))
  (setq s (rowslots BASEROWS T))
  (lg (strcat "baseline grid slots/row " (vl-princ-to-string (mapcar 'length s)) " total " (itoa (apply '+ (mapcar 'length s)))))
  (setq s (rowslots BASEROWS nil))
  (lg (strcat "baseline rows, segment packing " (vl-princ-to-string (mapcar 'length s)) " total " (itoa (apply '+ (mapcar 'length s)))))
  (foreach h '(915. 1200. 1500.)
    (foreach c '(1220. 1400. 1500. 1600. 1700. 1800. 1900. 2000. 2200. 2400.)
      (setq t0 (getvar "MILLISECS") r (regdp c h))
      (lg (strcat "H," (rtos h 2 0) ",C," (rtos c 2 0) ",slots," (itoa (car r)) ",rows," (itoa (length (cadr r))) "," (vl-princ-to-string (cadr r)) ",ms," (itoa (- (getvar "MILLISECS") t0))))))
  (princ))
(princ)
