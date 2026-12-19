;;; packages.el -*- no-byte-compile: t; -*-
;; All other package pins come from the pinned Doom modules revision.
(package! gptel :recipe (:host github :repo "karthink/gptel")
  :pin "ebb1fa72149996d260e94b521489c3f3bd9d1390")
;; Avoid unneeded C-family tooling; C/C++ and CMake remain enabled.
(package! disaster :disable t)
(package! glsl-mode :disable t)
(package! opencl-mode :disable t)
(package! demangle-mode :disable t)
