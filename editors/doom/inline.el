;;; inline.el -*- lexical-binding: t; -*-
(defvar-local devenv/inline-timer nil)
(defvar-local devenv/inline-overlay nil)
(defvar-local devenv/inline-generation 0)
(defvar-local devenv/inline-mode nil)

(defun devenv/inline-clear ()
  (interactive)
  (cl-incf devenv/inline-generation)
  (when devenv/inline-timer (cancel-timer devenv/inline-timer))
  (when devenv/inline-overlay (delete-overlay devenv/inline-overlay))
  (setq devenv/inline-timer nil devenv/inline-overlay nil))

(defun devenv/inline-accept ()
  (interactive)
  (when (and devenv/inline-overlay (= (point) (overlay-start devenv/inline-overlay)))
    (let ((text (overlay-get devenv/inline-overlay 'after-string)))
      (devenv/inline-clear)
      (insert (substring-no-properties text)))))

(defvar gptel-use-context)
(defvar gptel-use-tools)
(defun devenv/inline-request (buf pos tick generation)
  (when (and (buffer-live-p buf) (eq buf (window-buffer (selected-window))))
    (with-current-buffer buf
      (when (and devenv/inline-mode (= pos (point))
                 (= generation devenv/inline-generation)
                 (= tick (buffer-chars-modified-tick)))
        (let ((gptel-use-context nil) (gptel-use-tools nil))
          (gptel-request
           (buffer-substring-no-properties (max (point-min) (- pos 1200)) pos)
           :system "Complete the current code line. Return only its missing suffix, no markup."
           :stream nil
           :callback (lambda (answer _info)
                       (when (and (buffer-live-p buf) (stringp answer)
                                  (not (string-match-p "[\n\r`]" answer)))
                         (with-current-buffer buf
                           (when (and devenv/inline-mode (= pos (point))
                                      (= tick (buffer-chars-modified-tick))
                                      (= generation devenv/inline-generation))
                             (setq devenv/inline-overlay (make-overlay pos pos))
                             (overlay-put devenv/inline-overlay 'after-string
                                          (propertize answer 'face 'shadow))))))))))))

(defun devenv/inline-schedule ()
  (devenv/inline-clear)
  (when (and (eq this-command 'self-insert-command) (eolp) (not (bolp))
             buffer-file-name (not (file-remote-p buffer-file-name)))
    (setq devenv/inline-timer
          (run-with-idle-timer 1 nil #'devenv/inline-request (current-buffer)
                               (point) (buffer-chars-modified-tick) devenv/inline-generation))))

(define-minor-mode devenv/inline-mode
  "Request inline suggestions for this buffer only."
  :lighter " AI"
  (when devenv/inline-mode
    (setq devenv/inline-mode
          (and buffer-file-name (not (file-remote-p buffer-file-name))
               (require 'gptel nil t)
               (yes-or-no-p "현재 파일에서 커서 앞 최대 1200자를 gptel에 자동 전송할까요? "))))
  (devenv/inline-clear)
  (if devenv/inline-mode
      (add-hook 'post-command-hook #'devenv/inline-schedule nil t)
    (remove-hook 'post-command-hook #'devenv/inline-schedule t)))
