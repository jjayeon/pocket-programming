;; Mobile/terminal-friendly defaults
(setq inhibit-startup-screen t)
(menu-bar-mode -1)
(xterm-mouse-mode 1)
(global-display-line-numbers-mode 1)
(column-number-mode 1)
(setq-default indent-tabs-mode nil)

;; bind set-mark-command to bypass terminal nonsense
(global-set-key (kbd "C-c m") #'set-mark-command)

;; modern one-space sentence endings
(setq sentence-end-double-space nil)
