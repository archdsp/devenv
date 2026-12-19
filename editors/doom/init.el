;;; init.el -*- lexical-binding: t; -*-
;; No Evil, no default binding module: existing Emacs keys stay authoritative.
(doom! :completion (corfu +orderless) vertico
       :ui (popup +defaults)
       :emacs dired electric undo vc
       :term vterm
       :tools (lsp +eglot) magit
       :lang (cc +lsp) emacs-lisp json markdown (python +lsp) sh yaml)
