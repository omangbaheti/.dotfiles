;;; init.el --- Emacs initialization -*- lexical-binding: t; -*-
(setq user-emacs-directory "~/.emacs.d/")  ;; writable path for config
(setq package-user-dir "~/.emacs.d/elpa/") ;; writable path for installed packages
(setq elpaca-lock-file (expand-file-name "~/.dotfiles/emacs/elpaca.lock"))
;; Keep GC high during init, then restore reasonable values after startup
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 32 1024 1024)
                  gc-cons-percentage 0.1)))
(setq read-process-output-max (* 1024 1024 4))
(let* ((config-org (expand-file-name "~/.dotfiles/emacs/config.org"))
       (config-el  (expand-file-name "~/.dotfiles/emacs/config.el")))
  (if (or (not (file-exists-p config-el))
          (file-newer-than-file-p config-org config-el))
      (org-babel-load-file config-org)
    (load-file config-el)))

