;;; .emacs --- Compatibility entry point -*- lexical-binding: t; -*-
;; Doom initializes through ~/.emacs.d/early-init.el, before package.el / UI.
;; Never install packages while opening the editor.
(unless (featurep 'doom)
  (message "Doom is not installed. Run: bash ~/scripts/setup-editors.sh"))
