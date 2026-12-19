;;; early-init.el --- Load the managed Doom runtime early -*- lexical-binding: t; -*-
(setq package-enable-at-startup nil)
(let ((runtime (expand-file-name "~/.local/share/devenv/doom/")))
  (when (file-exists-p (expand-file-name "early-init.el" runtime))
    (setenv "EMACSDIR" runtime)
    (setenv "DOOMDIR" (expand-file-name "~/.config/doom/"))
    (setq user-emacs-directory runtime)
    (load (expand-file-name "early-init.el" runtime) nil t)))
