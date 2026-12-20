;;; config.el -*- lexical-binding: t; -*-
(setq doom-theme nil
      display-line-numbers-type t
      confirm-kill-emacs nil)
(setq-default tab-width 4 indent-tabs-mode nil)
(prefer-coding-system 'utf-8)
(column-number-mode 1)
(save-place-mode 1)
(add-hook 'prog-mode-hook #'hl-line-mode)
;; Both GUI and terminal get tool wrappers; they never replace project Python.
(let ((bin (expand-file-name "~/.local/bin")))
  (add-to-list 'exec-path bin)
  (setenv "PATH" (concat bin path-separator (getenv "PATH"))))
(when (eq system-type 'darwin)
  (setq mac-option-modifier 'meta mac-command-modifier 'super))

(after! corfu
  (setq corfu-auto t corfu-auto-delay 0.25 corfu-auto-prefix 2))
(after! eglot
  (setq eglot-autoshutdown t eglot-sync-connect 0
        eglot-events-buffer-config '(:size 0 :format full))
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode)
                 . ("clangd" "--background-index" "-j=2")))
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode)
                 . ("basedpyright-langserver" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((cmake-mode cmake-ts-mode) . ("cmake-language-server")))
  (add-to-list 'eglot-server-programs
               '((yaml-mode yaml-ts-mode) . ("yaml-language-server" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((json-mode json-ts-mode) . ("vscode-json-language-server" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((toml-ts-mode conf-toml-mode) . ("taplo" "lsp" "stdio"))))
(defun devenv/ensure-lsp (server)
  (when (and buffer-file-name (not (file-remote-p buffer-file-name))
             (executable-find server))
    (eglot-ensure)))
(dolist (entry '((yaml-mode yaml-ts-mode "yaml-language-server")
                 (json-mode json-ts-mode "vscode-json-language-server")
                 (conf-toml-mode toml-ts-mode "taplo")
                 (cmake-mode cmake-ts-mode "cmake-language-server")))
  (dolist (mode (butlast entry))
    (add-hook (intern (format "%s-hook" mode))
              (apply-partially #'devenv/ensure-lsp (car (last entry))))))
(add-to-list 'auto-mode-alist '("\\.toml\\'" . conf-toml-mode))

(defun devenv/project-root ()
  "Return project root, avoiding the home dotfiles repo for unrelated folders."
  (let ((root (and (fboundp 'projectile-project-root)
                   (ignore-errors (projectile-project-root)))))
    (if (and root (not (equal (file-truename root)
                             (file-truename (expand-file-name "~/")))))
        root
      default-directory)))

(defvar devenv/python-envs (make-hash-table :test #'equal))
(defun devenv/python-setup ()
  "Use project-selected or inherited conda Python without changing other projects."
  (let* ((prefix (or (gethash (devenv/project-root) devenv/python-envs)
                     (getenv "CONDA_PREFIX")))
         (python (if prefix (expand-file-name "bin/python" prefix)
                   (or (executable-find "python3") (executable-find "python")))))
    (when (and python (file-executable-p python))
      (setq-local python-shell-interpreter python)
      (setq-local eglot-workspace-configuration
                  `(:python (:pythonPath ,python)
                    :basedpyright (:analysis (:diagnosticMode "openFilesOnly"))))
      (when prefix
        (setq-local process-environment (copy-sequence process-environment))
        (setq-local exec-path (cons (expand-file-name "bin" prefix)
                                   (copy-sequence (default-value 'exec-path))))
        (setenv "CONDA_PREFIX" prefix)
        (setenv "PATH" (mapconcat #'identity exec-path path-separator))))))
(add-hook 'python-mode-hook #'devenv/python-setup)
(add-hook 'python-ts-mode-hook #'devenv/python-setup)

(defun devenv/python-env (prefix)
  "Select a conda PREFIX for this project's Python buffers, then reconnect LSP."
  (interactive "DConda environment directory: ")
  (unless (file-executable-p (expand-file-name "bin/python" prefix))
    (user-error "This directory has no executable bin/python"))
  (let ((root (devenv/project-root)) servers)
    (puthash root (directory-file-name (expand-file-name prefix)) devenv/python-envs)
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (and (derived-mode-p 'python-mode 'python-ts-mode)
                   (equal root (devenv/project-root)))
          (devenv/python-setup)
          (when (and (fboundp 'eglot-current-server) (eglot-current-server))
            (cl-pushnew (eglot-current-server) servers)))))
    (dolist (server servers) (eglot-reconnect server))))

(defun devenv/agent (command)
  "Start COMMAND in a project-specific terminal; reuse a live session."
  (unless (executable-find command)
    (user-error "%s is not installed or not on PATH" command))
  (require 'vterm)
  (let* ((default-directory (devenv/project-root))
         (name (format "*%s:%s*" command (abbreviate-file-name default-directory)))
         (buffer (get-buffer name)))
    (if (and buffer (process-live-p (get-buffer-process buffer)))
        (pop-to-buffer buffer)
      (vterm name)
      (vterm-send-string command)
      (vterm-send-return))))
(defun my/codex-vterm () (interactive) (devenv/agent "codex"))
(defun my/aider-vterm () (interactive) (devenv/agent "aider"))
(defun devenv/claude () (interactive) (devenv/agent "claude"))
(autoload 'gptel "gptel" nil t)
(autoload 'gptel-send "gptel" nil t)
(after! gptel (setq gptel-default-mode 'markdown-mode))
(load! "inline")

;; Preserve original prefixes; don't inherit Doom's C-c leader bindings.
(defvar devenv/ai-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "a") #'gptel)
    (define-key map (kbd "t") #'devenv/inline-mode)
    (define-key map (kbd "y") #'devenv/inline-accept)
    (define-key map (kbd "n") #'devenv/inline-clear)
    (define-key map (kbd "s") #'gptel-send)
    (define-key map (kbd "c") #'my/codex-vterm)
    (define-key map (kbd "i") #'my/aider-vterm)
    (define-key map (kbd "l") #'devenv/claude)
    map))
(defvar devenv/claude-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "c") #'devenv/claude)
    map))
(defvar devenv/keys-mode-map
  (let ((map (make-sparse-keymap)))
    (dolist (entry '(("<f10>" . describe-function) ("<f12>" . describe-key)
                     ("M-9" . split-window-vertically) ("M-0" . split-window-horizontally)
                     ("M-p" . delete-window) ("M-_" . shrink-window-horizontally)
                     ("M-+" . enlarge-window-horizontally)
                     ("M--" . shrink-window) ("M-=" . enlarge-window)
                     ("C-c <left>" . windmove-left) ("C-c <right>" . windmove-right)
                     ("C-c <up>" . windmove-up) ("C-c <down>" . windmove-down)
                     ("C-s" . consult-line) ("C-x b" . consult-buffer)
                     ("M-g g" . consult-goto-line) ("C-c s" . consult-ripgrep)
                     ("C-c b" . consult-buffer) ("C-c f" . consult-find)
                     ("C-x g" . magit-status) ("C-c e" . devenv/python-env)))
      (define-key map (kbd (car entry)) (cdr entry)))
    (define-key map (kbd "C-c a") devenv/ai-map)
    (define-key map (kbd "C-c c") devenv/claude-map)
    map))
(define-minor-mode devenv/keys-mode
  "Personal keys take priority in editing buffers." :lighter nil)
(defun devenv/enable-keys ()
  (unless (or (minibufferp) (derived-mode-p 'term-mode 'vterm-mode 'comint-mode))
    (devenv/keys-mode 1)))
(add-hook 'after-change-major-mode-hook #'devenv/enable-keys)
(add-hook 'doom-after-init-hook
          (lambda () (dolist (buffer (buffer-list))
                       (with-current-buffer buffer (devenv/enable-keys)))))
(after! projectile
  (define-key devenv/keys-mode-map (kbd "C-c p") projectile-command-map)
  ;; Home itself is tracked, so don't index it as one enormous source project.
  (add-to-list 'projectile-ignored-projects (expand-file-name "~/")))

(unless (fboundp 'projectile-command-map)
  (autoload 'projectile-command-map "projectile" nil t 'keymap))
(define-key devenv/keys-mode-map (kbd "C-c p") 'projectile-command-map)
