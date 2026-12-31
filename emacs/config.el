;;; config.el --- Tangled Emacs configuration -*- lexical-binding: t; -*-
;; (setq debug-on-error t)
;; why is emacs throwing a warning here
;; (setq elpaca-core-date '(20251229))

(setq warning-minimum-level :error)
(defvar elpaca-installer-version 0.12)
(defvar elpaca-directory (expand-file-name "elpaca/" user-emacs-directory))
(defvar elpaca-builds-directory (expand-file-name "builds/" elpaca-directory))
(defvar elpaca-sources-directory (expand-file-name "sources/" elpaca-directory))
(defvar elpaca-order '(elpaca :repo "https://github.com/progfolio/elpaca.git"
                              :ref nil :depth 1 :inherit ignore
                              :files (:defaults "elpaca-test.el" (:exclude "extensions"))
                              :build (:not elpaca-activate)))
(let* ((repo  (expand-file-name "elpaca/" elpaca-sources-directory))
       (build (expand-file-name "elpaca/" elpaca-builds-directory))
       (order (cdr elpaca-order))
       (default-directory repo))
  (add-to-list 'load-path (if (file-exists-p build) build repo))
  (unless (file-exists-p repo)
    (make-directory repo t)
    (when (<= emacs-major-version 28) (require 'subr-x))
    (condition-case-unless-debug err
        (if-let* ((buffer (pop-to-buffer-same-window "*elpaca-bootstrap*"))
                  ((zerop (apply #'call-process `("git" nil ,buffer t "clone"
                                                  ,@(when-let* ((depth (plist-get order :depth)))
                                                      (list (format "--depth=%d" depth) "--no-single-branch"))
                                                  ,(plist-get order :repo) ,repo))))
                  ((zerop (call-process "git" nil buffer t "checkout"
                                        (or (plist-get order :ref) "--"))))
                  (emacs (concat invocation-directory invocation-name))
                  ((zerop (call-process emacs nil buffer nil "-Q" "-L" "." "--batch"
                                        "--eval" "(byte-recompile-directory \".\" 0 'force)")))
                  ((require 'elpaca))
                  ((elpaca-generate-autoloads "elpaca" repo)))
            (progn (message "%s" (buffer-string)) (kill-buffer buffer))
          (error "%s" (with-current-buffer buffer (buffer-string))))
      ((error) (warn "%s" err) (delete-directory repo 'recursive))))
  (unless (require 'elpaca-autoloads nil t)
    (require 'elpaca)
    (elpaca-generate-autoloads "elpaca" repo)
    (let ((load-source-file-function nil)) (load "./elpaca-autoloads"))))
(add-hook 'after-init-hook #'elpaca-process-queues)
(elpaca `(,@elpaca-order))

;; Install a package via the elpaca macro
;; See the "recipes" section of the manual for more details.

;; (elpaca example-package)
;; Install use-package support
(elpaca elpaca-use-package
  ;; Enable use-package :ensure support for Elpaca.
  (elpaca-use-package-mode))

(elpaca-wait)
;;Turns off elpaca-use-package-mode current declaration
;;Note this will cause evaluate the declaration immediately. It is not deferred.
;;Useful for configuring built-in emacs features.
(use-package emacs :ensure nil :config (setq ring-bell-function #'ignore))

;; (use-package benchmark-init
;;   :ensure t
;;   :config
;;   ;; To disable collection of benchmark data after init is done.
;;   (add-hook 'after-init-hook 'benchmark-init/deactivate))

;; (setq use-package-compute-statistics t)

(setq evil-want-keybinding nil)
(setq evil-want-integration t)

(use-package evil
  :ensure t
  :init
  (setq evil-vsplit-window-right t)
  (setq evil-split-window-below t)
  (setq evil-search-module 'evil-search)
  (setq evil-undo-system 'undo-fu)
  (evil-mode)
  :config
  (define-key evil-insert-state-map (kbd "C-n") nil)
  (define-key evil-insert-state-map (kbd "C-p") nil)
)

(use-package evil-collection
  :ensure t
  :after evil
  :config
  (setq evil-collection-mode-list
        '(dashboard dired ibuffer flycheck helpful xref magit embark info))
  (evil-collection-init))

(use-package evil-tutor
  :ensure t
  :commands (evil-tutor-start evil-tutor-resume)
  )

(defun my-evil-scroll-up-and-center ()
  (interactive)
  (evil-scroll-up nil)
  (recenter))

(defun my-evil-scroll-down-and-center ()
  (interactive)
  (evil-scroll-down nil)
  (recenter))

(with-eval-after-load 'evil-maps
  (define-key evil-motion-state-map (kbd "SPC") nil)
  (define-key evil-motion-state-map (kbd "RET") nil)
  (define-key evil-motion-state-map (kbd "TAB") nil)
  (define-key evil-normal-state-map (kbd "C-b") #'my-evil-scroll-up-and-center)
  (define-key evil-normal-state-map (kbd "C-d") #'my-evil-scroll-down-and-center))
  

;;setting RETURN key in org-mode to follow links
(setq org-return-follows-link t)

(use-package evil-snipe
  :ensure t
  :after evil
  :demand t
  :config
  (setq evil-snipe-scope 'line
        evil-snipe-repeat-scope 'whole-visible
        evil-snipe-smart-case t)
  (evil-snipe-mode 1)
  (evil-snipe-override-mode 1))

(use-package evil-surround
  :ensure t
  :config
  (global-evil-surround-mode 1))

(use-package evil-goggles
  :ensure t
  :config
  (evil-goggles-mode)
  (setq evil-goggles-enable-paste t)
  (setq evil-goggles-enable-yank t)
  (setq evil-goggles-duration 0.100) 
  ;; Define custom colors instead of using diff faces
  (custom-set-faces
   '(evil-goggles-delete-face ((t (:background "#ff6c6b" :foreground "white"))))
   '(evil-goggles-paste-face ((t (:background "#98be65" :foreground "black"))))
   '(evil-goggles-yank-face ((t (:background "#ECBE7B" :foreground "black"))))
   '(evil-goggles-indent-face ((t (:background "#FFFFFF" :foreground "black"))))
   '(evil-goggles-change-face ((t (:background "#c678dd" :foreground "white"))))))

(use-package evil-nerd-commenter
  :ensure t
  :commands (evilnc-comment-or-uncomment-lines
             evilnc-comment-operator
             evilnc-inner-comment
             evilnc-outer-commenter)
  )

(use-package evil-mc
  :ensure t
  :after evil
  :config
  (global-evil-mc-mode 1)
  (evil-define-key '(normal visual) evil-mc-key-map
    (kbd "C-n") nil
    (kbd "C-p") nil)
  (evil-define-key 'visual evil-mc-key-map
    "A" #'evil-mc-make-cursor-in-visual-selection-end
    "I" #'evil-mc-make-cursor-in-visual-selection-beg))

;; (use-package flash
;;   :ensure (:host github :repo "Prgebish/flash")
;;   :defer t
;;   :commands (flash-jump flash-jump-continue
;;              flash-treesitter)
;;   :bind ("s-j" . flash-jump)
;;   :custom
;;   (flash-multi-window t)
;;   :init
;;   ;; Evil integration (simple setup)
;;   (with-eval-after-load 'evil
;;     (require 'flash-evil)
;;     (flash-evil-setup t))  ; t = also set up f/t/F/T char motions
;;   :config
;;   ;; Search integration (labels during C-s, /, ?)
;;   (require 'flash-isearch)
;;   (flash-isearch-mode 1))

(use-package doom-themes
  :ensure t
  :init
  ;; Global settings (defaults) - use SETQ to set variables
  :config
  ;; temp fix?
  (setcdr (assoc 'gnus-group-news-low-empty doom-themes-base-faces)
          '(:inherit 'gnus-group-mail-1-empty :weight 'normal))
  
  (load-theme 'doom-nord-aurora t)
  (setq doom-themes-enable-bold t)
  (setq doom-themes-enable-italic t)
  ;; (setq doom-themes-treemacs-theme "doom-nord")
  ;; Enable flashing mode-line on errors
  (doom-themes-visual-bell-config)
  ;; Enable custom neotree theme (nerd-icons must be installed!)
  (doom-themes-neotree-config)
  ;; or for treemacs users
  (doom-themes-treemacs-config)
  ;; Corrects (and improves) org-mode's native fontification.
  (doom-themes-org-config))

(use-package doom-modeline
  :ensure t
  :init (doom-modeline-mode 1))
;; If non-nil, cause imenu to see `doom-modeline' declarations.
;; This is done by adjusting `lisp-imenu-generic-expression' to
;; include support for finding `doom-modeline-def-*' forms.
;; Must be set before loading doom-modeline.
(setq doom-modeline-support-imenu t)

;; How tall the mode-line should be. It's only respected in GUI.
;; If the actual char height is larger, it respects the actual height.
(setq doom-modeline-height 25)

;; How wide the mode-line bar should be. It's only respected in GUI.
(setq doom-modeline-bar-width 4)

;; Whether to use hud instead of default bar. It's only respected in GUI.
(setq doom-modeline-hud nil)

;; The limit of the window width.
;; If `window-width' is smaller than the limit, some information won't be
;; displayed. It can be an integer or a float number. `nil' means no limit."
(setq doom-modeline-window-width-limit 85)

;; Override attributes of the face used for padding.
;; If the space character is very thin in the modeline, for example if a
;; variable pitch font is used there, then segments may appear unusually close.
;; To use the space character from the `fixed-pitch' font family instead, set
;; this variable to `(list :family (face-attribute 'fixed-pitch :family))'.
(setq doom-modeline-spc-face-overrides nil)

;; How to detect the project root.
;; nil means to use `default-directory'.
;; The project management packages have some issues on detecting project root.
;; e.g. `projectile' doesn't handle symlink folders well, while `project' is unable
;; to hanle sub-projects.
;; You can specify one if you encounter the issue.
(setq doom-modeline-project-detection 'auto)

;; Determines the style used by `doom-modeline-buffer-file-name'.
;;
;; Given ~/Projects/FOSS/emacs/lisp/comint.el
;;   auto => emacs/l/comint.el (in a project) or comint.el
;;   truncate-upto-project => ~/P/F/emacs/lisp/comint.el
;;   truncate-from-project => ~/Projects/FOSS/emacs/l/comint.el
;;   truncate-with-project => emacs/l/comint.el
;;   truncate-except-project => ~/P/F/emacs/l/comint.el
;;   truncate-upto-root => ~/P/F/e/lisp/comint.el
;;   truncate-all => ~/P/F/e/l/comint.el
;;   truncate-nil => ~/Projects/FOSS/emacs/lisp/comint.el
;;   relative-from-project => emacs/lisp/comint.el
;;   relative-to-project => lisp/comint.el
;;   file-name => comint.el
;;   file-name-with-project => FOSS|comint.el
;;   buffer-name => comint.el<2> (uniquify buffer name)
;;
;; If you are experiencing the laggy issue, especially while editing remote files
;; with tramp, please try `file-name' style.
;; Please refer to https://github.com/bbatsov/projectile/issues/657.
(setq doom-modeline-buffer-file-name-style 'auto)

;; Whether display icons in the mode-line.
;; While using the server mode in GUI, should set the value explicitly.
(setq doom-modeline-icon t)

;; Whether display the icon for `major-mode'. It respects option `doom-modeline-icon'.
(setq doom-modeline-major-mode-icon t)

;; Whether display the colorful icon for `major-mode'.
;; It respects `nerd-icons-color-icons'.
(setq doom-modeline-major-mode-color-icon t)

;; Whether display the icon for the buffer state. It respects option `doom-modeline-icon'.
(setq doom-modeline-buffer-state-icon t)

;; Whether display the modification icon for the buffer.
;; It respects option `doom-modeline-icon' and option `doom-modeline-buffer-state-icon'.
(setq doom-modeline-buffer-modification-icon t)

;; Whether display the lsp icon. It respects option `doom-modeline-icon'.
(setq doom-modeline-lsp-icon t)

;; Whether display the time icon. It respects option `doom-modeline-icon'.
(setq doom-modeline-time-icon t)

;; Whether display the live icons of time.
;; It respects option `doom-modeline-icon' and option `doom-modeline-time-icon'.
(setq doom-modeline-time-live-icon t)

;; Whether to use an analogue clock svg as the live time icon.
;; It respects options `doom-modeline-icon', `doom-modeline-time-icon', and `doom-modeline-time-live-icon'.
(setq doom-modeline-time-analogue-clock t)

;; The scaling factor used when drawing the analogue clock.
(setq doom-modeline-time-clock-size 0.7)

;; Whether to use unicode as a fallback (instead of ASCII) when not using icons.
(setq doom-modeline-unicode-fallback nil)

;; Whether display the buffer name.
(setq doom-modeline-buffer-name t)

;; Whether highlight the modified buffer name.
(setq doom-modeline-highlight-modified-buffer-name t)

;; When non-nil, mode line displays column numbers zero-based.
;; See `column-number-indicator-zero-based'.
(setq doom-modeline-column-zero-based t)

;; Specification of \"percentage offset\" of window through buffer.
;; See `mode-line-percent-position'.
(setq doom-modeline-percent-position '(-3 "%p"))

;; Format used to display line numbers in the mode line.
;; See `mode-line-position-line-format'.
(setq doom-modeline-position-line-format '("%l"))

;; Format used to display column numbers in the mode line.
;; See `mode-line-position-column-format'.
(setq doom-modeline-position-column-format '("C%c"))

;; Format used to display combined line/column numbers in the mode line. See `mode-line-position-column-line-format'.
(setq doom-modeline-position-column-line-format '("%l:%c"))

;; Whether display the minor modes in the mode-line.
(setq doom-modeline-minor-modes nil)

;; If non-nil, a word count will be added to the selection-info modeline segment.
(setq doom-modeline-enable-word-count nil)

;; Major modes in which to display word count continuously.
;; Also applies to any derived modes. Respects `doom-modeline-enable-word-count'.
;; If it brings the sluggish issue, disable `doom-modeline-enable-word-count' or
;; remove the modes from `doom-modeline-continuous-word-count-modes'.
(setq doom-modeline-continuous-word-count-modes '(markdown-mode gfm-mode org-mode))

;; Whether display the buffer encoding.
(setq doom-modeline-buffer-encoding t)

;; Whether display the indentation information.
(setq doom-modeline-indent-info nil)

;; Whether display the total line number
(setq doom-modeline-total-line-number nil)

;; Whether display the icon of vcs segment. It respects option `doom-modeline-icon'."
(setq doom-modeline-vcs-icon t)

;; The maximum displayed length of the branch name of version control.
(setq doom-modeline-vcs-max-length 15)

;; The function to display the branch name.
(setq doom-modeline-vcs-display-function #'doom-modeline-vcs-name)

;; Alist mapping VCS states to their corresponding faces.
;; See `vc-state' for possible values of the state.
;; For states not explicitly listed, the `doom-modeline-vcs-default' face is used.
(setq doom-modeline-vcs-state-faces-alist
      '((needs-update . (doom-modeline-warning bold))
        (removed . (doom-modeline-urgent bold))
        (conflict . (doom-modeline-urgent bold))
        (unregistered . (doom-modeline-urgent bold))))

;; Whether display the icon of check segment. It respects option `doom-modeline-icon'.
(setq doom-modeline-check-icon t)

;; If non-nil, only display one number for check information if applicable.
(setq doom-modeline-check-simple-format nil)

;; The maximum number displayed for notifications.
(setq doom-modeline-number-limit 99)

;; Whether display the project name. Non-nil to display in the mode-line.
(setq doom-modeline-project-name t)

;; Whether display the workspace name. Non-nil to display in the mode-line.
(setq doom-modeline-workspace-name t)

;; Whether display the perspective name. Non-nil to display in the mode-line.
(setq doom-modeline-persp-name t)

;; If non nil the default perspective name is displayed in the mode-line.
(setq doom-modeline-display-default-persp-name nil)

;; If non nil the perspective name is displayed alongside a folder icon.
(setq doom-modeline-persp-icon t)

;; Whether display the `lsp' state. Non-nil to display in the mode-line.
(setq doom-modeline-lsp t)

;; Whether display the GitHub notifications. It requires `ghub' package.
(setq doom-modeline-github nil)

;; The interval of checking GitHub.
(setq doom-modeline-github-interval (* 30 60))

;; Whether display the modal state.
;; Including `evil', `overwrite', `god', `ryo' and `xah-fly-keys', etc.
(setq doom-modeline-modal t)

;; Whether display the modal state icon.
;; Including `evil', `overwrite', `god', `ryo' and `xah-fly-keys', etc.
(setq doom-modeline-modal-icon t)

;; Whether display the modern icons for modals.
(setq doom-modeline-modal-modern-icon t)

;; When non-nil, always show the register name when recording an evil macro.
(setq doom-modeline-always-show-macro-register nil)

;; Whether display the gnus notifications.
(setq doom-modeline-gnus t)

;; Whether gnus should automatically be updated and how often (set to 0 or smaller than 0 to disable)
(setq doom-modeline-gnus-timer 2)

;; Wheter groups should be excludede when gnus automatically being updated.
(setq doom-modeline-gnus-excluded-groups '("dummy.group"))

;; Whether display the IRC notifications. It requires `circe' or `erc' package.
(setq doom-modeline-irc t)

;; Function to stylize the irc buffer names.
(setq doom-modeline-irc-stylize 'identity)

;; Whether display the battery status. It respects `display-battery-mode'.
(setq doom-modeline-battery t)

;; Whether display the time. It respects `display-time-mode'.
(setq doom-modeline-time t)

;; Whether display the misc segment on all mode lines.
;; If nil, display only if the mode line is active.
(setq doom-modeline-display-misc-in-all-mode-lines t)

;; The function to handle `buffer-file-name'.
(setq doom-modeline-buffer-file-name-function #'identity)

;; The function to handle `buffer-file-truename'.
(setq doom-modeline-buffer-file-truename-function #'identity)

;; Whether display the environment version.
(setq doom-modeline-env-version t)
;; Or for individual languages
(setq doom-modeline-env-enable-python t)
(setq doom-modeline-env-enable-ruby t)
(setq doom-modeline-env-enable-perl t)
(setq doom-modeline-env-enable-go t)
(setq doom-modeline-env-enable-elixir t)
(setq doom-modeline-env-enable-rust t)

;; Change the executables to use for the language version string
(setq doom-modeline-env-python-executable "python") ; or `python-shell-interpreter'
;;(setq doom-modeline-env-ruby-executable "ruby")
;;(setq doom-modeline-env-perl-executable "perl")
;;(setq doom-modeline-env-go-executable "go")
;;(setq doom-modeline-env-elixir-executable "iex")
;;(setq doom-modeline-env-rust-executable "rustc")

;; What to display as the version while a new one is being loaded
(setq doom-modeline-env-load-string "...")

;; By default, almost all segments are displayed only in the active window. To
;; display such segments in all windows, specify e.g.

;; Hooks that run before/after the modeline version string is updated
(setq doom-modeline-before-update-env-hook nil)
(setq doom-modeline-after-update-env-hook nil)

(use-package anzu
  :ensure t
  :config (global-anzu-mode +1))

;; evil integration
(use-package evil-anzu
  :ensure t
  :after (evil anzu))

;; (use-package telephone-line
;;   :ensure t
;;   :init
;;   (telephone-line-mode 1)
;;   :config

;;   (setq telephone-line-height 24)
;;   (setq telephone-line-evil-use-short-tag nil))

(use-package projectile
  :ensure t
  :defer t
  :hook (after-init . projectile-mode))

(use-package dashboard
  :ensure t 
  :init
  (setq initial-buffer-choice 'dashboard-open)
  (setq dashboard-set-heading-icons t)
  ;; (setq dashboard-footer-messages nil)
  (setq dashboard-set-footer nil)
  (setq dashboard-set-navigator t)
  (setq dashboard-set-file-icons t)
  (setq dashboard-startup-banner
        (let ((banner (expand-file-name "~/.dotfiles/emacs/NixOS.png")))
          (if (file-exists-p banner) banner 'official)))  ;; use custom image as banner
  (setq dashboard-image-banner-max-height 200)
  (setq dashboard-image-banner-max-width 200)
  (setq dashboard-projects-backend 'projectile)
  (setq dashboard-footer-messages '(""))
  (setq dashboard-center-content t) ;; set to 't' for centered content
  (setq dashboard-items '((recents . 10)
                          ;; (agenda . 5)
                          (projects . 3)
                          ))
  
  :custom
  (dashboard-modify-heading-icons '((recents . "file-text")
                                    (bookmarks . "book")))
  :config
  (dashboard-setup-startup-hook))

(defun keyboard-quit-dwim ()
  (interactive)
  (cond
   ((region-active-p)
    (keyboard-quit))
   ((derived-mode-p 'completion-list-mode)
    (delete-completion-window))
   ((> (minibuffer-depth) 0)
    (abort-recursive-edit))
   (t
    (keyboard-quit))))

(define-key global-map (kbd "C-g") #'keyboard-quit-dwim)

(require 'windmove)

;;;###autoload
(defun buf-move-up ()
  "Swap the current buffer and the buffer above the split.
If there is no split, ie now window above the current one, an
error is signaled."
  ;;  "Switches between the current buffer, and the buffer above the
  ;;  split, if possible."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'up))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (null other-win)
        (error "No window above this one")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))

;;;###autoload
(defun buf-move-down ()
  "Swap the current buffer and the buffer under the split.
If there is no split, ie now window under the current one, an
error is signaled."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'down))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (or (null other-win) 
            (string-match "^ \\*Minibuf" (buffer-name (window-buffer other-win))))
        (error "No window under this one")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))

;;;###autoload
(defun buf-move-left ()
  "Swap the current buffer and the buffer on the left of the split.
If there is no split, ie now window on the left of the current
one, an error is signaled."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'left))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (null other-win)
        (error "No left split")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))

;;;###autoload
(defun buf-move-right ()
  "Swap the current buffer and the buffer on the right of the split.
If there is no split, ie now window on the right of the current
one, an error is signaled."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'right))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (null other-win)
        (error "No right split")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))

(use-package posframe
  :ensure t
  )

(use-package ace-window
  :ensure t
  :custom
  (aw-keys '(?a ?s ?d ?f ?g ?h ?j ?k ?l))
  (aw-scope 'frame)
  ;; (aw-scope 'global)
  (aw-dispatch-always nil)
  (aw-background t)
  (aw-minibuffer-flag t)
  :config
  (if (daemonp)
      (add-hook 'server-after-make-frame-hook
                (lambda ()
                  (when (display-graphic-p)
                    (ace-window-posframe-mode 1))))
    (when (display-graphic-p)
      (ace-window-posframe-mode 1)))
  (set-face-attribute 'aw-background-face nil :foreground "gray40")
  (set-face-attribute 'aw-leading-char-face nil
                      :weight 'bold
                      :foreground "#ECEFF4"
                      :background "#3B4252"
                      :height 2.0)
  (setq aw-dispatch-alist
        '((?0 aw-swap-window "Swap Windows")
          (?M aw-move-window "Move Window")
          (?m aw-swap-window "Swap Windows")
          (?c aw-copy-window "Copy Window")
          (?x aw-delete-window "Delete Window")
          (?j aw-switch-buffer-in-window "Select Buffer")
          (?n aw-flip-window)
          (?u aw-switch-buffer-other-window "Switch Buffer Other Window")
          (?v aw-split-window-vert "Split Vert Window")
          (?b aw-split-window-horz "Split Horz Window")
          (?o delete-other-windows "Delete Other Windows")
          (?? aw-show-dispatch-help))))

(defun ace-window-with-help ()
  "Call ace-window with dispatch and help."
  (interactive)
  (let ((aw-dispatch-always t))
    (aw-show-dispatch-help)
    (ace-window current-prefix-arg)))

(defun my/setup-fonts ()
  "Configure default, variable-pitch, fixed-pitch, and emoji fonts (daemon-safe)."
  (when (display-graphic-p)
    (set-face-attribute 'default nil
                        :font "JetBrainsMono Nerd Font Mono"
                        :height 110
                        :weight 'medium)
    (set-face-attribute 'variable-pitch nil
                        :family (or (car (seq-filter
                                          (lambda (f) (member f (font-family-list)))
                                          '("Ubuntu" "DejaVu Sans" "Arial")))
                                    "Sans")
                        :height 140)
    (set-face-attribute 'fixed-pitch nil
                        :font "JetBrainsMono Nerd Font Mono"
                        :height 110
                        :weight 'medium)
    (set-fontset-font t 'emoji (font-spec :family "Noto Color Emoji") nil 'prepend))
  ;; Makes commented text and keywords italics
  (set-face-attribute 'font-lock-comment-face nil :slant 'italic)
  (set-face-attribute 'font-lock-keyword-face nil :slant 'italic))

(if (daemonp)
    (add-hook 'server-after-make-frame-hook #'my/setup-fonts)
  (my/setup-fonts))

(add-to-list 'default-frame-alist '(font . "JetBrainsMono Nerd Font-11"))
(setq-default line-spacing 0.12)

;; (use-package emojify
;;   :ensure t
;;   :config
;;   (when (member "Noto Color Emoji" (font-family-list))
;;     (set-fontset-font t 'symbol (font-spec :family "Noto Color Emoji") nil 'prepend))
;;   (setq emojify-display-style 'unicode)
;;   (setq emojify-emoji-styles '(unicode))
;;   (global-emojify-mode 1))

(setq frame-title-format "%b")
(setq window-divider-default-bottom-width 1)
(setq window-divider-default-right-width 1)
(set-fringe-mode 10)               ; give some breathing room
(blink-cursor-mode 0)              ; disable blinking cursor
(pixel-scroll-precision-mode 1)
(setq mouse-wheel-scroll-amount-horizontal 20)
(setq use-short-answers t) ;; When emacs asks for "yes" or "no", let "y" or "n" suffice
(setq confirm-kill-emacs 'yes-or-no-p) ;; Confirm to quit

(setq savehist-additional-variables
      '(search-ring regexp-search-ring kill-ring))

(add-hook 'savehist-save-hook
          (lambda ()
            (setq kill-ring
                  (mapcar #'substring-no-properties
                          (cl-remove-if-not #'stringp kill-ring)))))
(savehist-mode 1)
(save-place-mode 1)
(recentf-mode 1)

(setq org-preview-latex-default-process 'dvisvgm)

(global-display-line-numbers-mode 1)
;; (global-visual-line-mode t)
(setq truncate-lines nil)
(setq display-line-numbers-type 'relative)

(setq backup-directory-alist '((".*" . "~/.local/share/Trash/files")))

(global-set-key [escape] 'keyboard-escape-quit)

;; Safe defaults so missing authinfo.el on new machines never causes void-variable errors
(defvar azure-api nil)
(defvar openrouter-api nil)
(defvar opencode-api nil)
(defvar tavily-api nil)
(defvar exa-api nil)
(defvar spotify_client_id nil)
(defvar spotify_client_secret nil)

(let ((authinfo-file (expand-file-name "~/.secrets/authinfo.el")))
  (if (file-readable-p authinfo-file)
      (load authinfo-file nil 'nomessage)
    (message "WARNING: Secrets file not found: %s (API keys will be unset)" authinfo-file)
    (display-warning 'init
                     (format "Secrets file not found: %s (API keys will be unset)" authinfo-file)
                     :warning)))

(use-package sops
  :ensure (:type git :host github :repo "djgoku/sops")
  :init
  (global-sops-mode 1))

(setq tramp-default-method "ssh")
(prefer-coding-system 'utf-8-unix)
(setq-default buffer-file-coding-system 'utf-8-unix)
(setq tramp-use-ssh-controlmaster-options nil)

(delete-selection-mode 1)
(electric-indent-mode 1)
(electric-pair-mode 1)
(setq org-edit-src-content-indentation 0)
(defun my-org-electric-pair-hook ()
  (add-function :before-until (local 'electric-pair-inhibit-predicate)
                (lambda (c) (eq c ?<))))
(add-hook 'org-mode-hook #'my-org-electric-pair-hook)

(use-package undo-fu
  :ensure t
  )

(use-package helpful
  :ensure t
  :commands (helpful-callable helpful-variable helpful-key helpful-command))

(global-set-key (kbd "C-=") 'text-scale-increase)
(global-set-key (kbd "C--") 'text-scale-decrease)
(global-set-key (kbd "<C-wheel-up>") 'text-scale-increase)
(global-set-key (kbd "<C-wheel-down>") 'text-scale-decrease)

(setq shell-command-switch "-ic")

(setq-default bidi-display-reordering 'left-to-right
              bidi-paragraph-direction 'left-to-right)
(setq bidi-inhibit-bpa t)

(setq redisplay-skip-fontification-on-input t)

(setq-default cursor-in-non-selected-windows nil)

(setq highlight-nonselected-windows nil)

(setq kill-do-not-save-duplicates t)

(setq window-combination-resize t)

(setq set-mark-command-repeat-pop t)

(advice-add 'save-place-find-file-hook :after
            (lambda (&rest _)
              (when buffer-file-name (ignore-errors (recenter)))))

(use-package clipetty
  :ensure t
  :hook ( tty-setup . global-clipetty-mode))

(setq font-lock-multiline t)
;; (setq jit-lock-defer-time 0) ; Immediate fontification
(setq fast-but-imprecise-scrolling nil)
(setq org-hide-emphasis-markers t)
(use-package org
  :ensure nil
  :mode ("\\.org\\'" . org-mode)
  :commands (org-agenda org-capture org-store-link)
  :config
  ;; Fold all drawers (e.g., PROPERTIES, LOGBOOK) by default
  (setq org-ellipsis "  ")
  (setq org-startup-folded t)              
  (setq org-cycle-hide-drawers 'all)
  (setq org-src-fontify-natively t)
  (setq jit-lock-contextually t)
  (setq org-log-done 'note)
  (setq org-confirm-babel-evaluate nil)
  (add-hook 'org-babel-after-execute-hook #'org-display-inline-images)
  )

(use-package evil-org
  :ensure t
  :diminish evil-org-mode
  :after org
  :config
  (add-hook 'org-mode-hook 'evil-org-mode)
  (add-hook 'evil-org-mode-hook
            (lambda () (evil-org-set-key-theme))))

(use-package toc-org
  :ensure t
  :commands toc-org-enable
  :hook (org-mode . toc-org-mode))

;; org-modern handles heading bullets & fold stars; keep org-indent-mode only
(add-hook 'org-mode-hook #'org-indent-mode)

(require 'org-tempo)

(tempo-define-template "jupyter-python"
                       '("#+begin_src jupyter-python :tangle temp.py :session py :async yes :pandoc t"
                         n p n
                         "#+end_src")
                       "<jpy"
                       "Insert Jupyter Python block"
                       'org-tempo-tags)


(tempo-define-template "jupyter-R"
                       '("#+begin_src jupyter-R :session R :async yes :pandoc t"
                         n p n
                         "#+end_src")
                       "<jpr"
                       "Insert Jupyter-R block"
                       'org-tempo-tags)

(tempo-define-template "python"
                       '("#+begin_src python :tangle temp.py :session py :results output"
                         n p n
                         "#+end_src")
                       "<py"
                       "Insert Python block"
                       'org-tempo-tags)

(tempo-define-template "emacs-lisp"
                       '("#+begin_src emacs-lisp"
                         n p n
                         "#+end_src")
                       "<el"
                       "Insert Emacs Lisp block"
                       'org-tempo-tags)

(tempo-define-template "nix"
                       '("#+begin_src nix"
                         n p n
                         "#+end_src")
                       "<n"
                       "Insert Nix block"
                       'org-tempo-tags)

(tempo-define-template "rust"
                       '("#+begin_src rust"
                         n p n
                         "#+end_src")
                       "<rs"
                       "Insert Rust block"
                       'org-tempo-tags)

(tempo-define-template "go"
                       '("#+begin_src go"
                         n p n
                         "#+end_src")
                       "<go"
                       "Insert Go block"
                       'org-tempo-tags)

;; Define TODO keywords & faces before org-modern references them
(setq org-todo-keywords
      '((sequence "TODO(t)" "DOING(s)" "BLOCKED(b)" "|" "DONE(d)" "CANCELLED(c)")))

(setq org-todo-keyword-faces
      '(("TODO"      . (:foreground "white" :background "#FF5964"     :weight bold))
        ("DOING"     . (:foreground "black" :background "#FFF4AD"     :weight bold))
        ("BLOCKED"   . (:foreground "white" :background "DarkOrange3" :weight bold))
        ("DONE"      . (:foreground "white" :background "#ABD1B5"     :weight bold))
        ("CANCELLED" . (:foreground "white" :background "DimGray"     :weight bold))))

(use-package org-modern
  :ensure t
  :hook (org-mode . org-modern-mode)
  :config
  (dolist (face '(window-divider
                  window-divider-first-pixel
                  window-divider-last-pixel))
    (face-spec-reset-face face)
    (set-face-foreground face (face-attribute 'default :background)))
  (set-face-background 'fringe (face-attribute 'default :background))
  (setq org-modern-todo-faces org-todo-keyword-faces)
  (setq org-modern-todo t)
  (setq org-modern-tag t)
  (setq org-modern-fold-stars 
        '(("" . "")     ; Down arrow when folded, right arrow when expanded
          ("" . "") 
          ("" . "")
          ("" . "")
          ("" . "")))
  (setq ;;org-modern-star '("◉" "○" "✸" "✿")
   org-modern-table t 
   org-modern-checkbox '((?X . "") (?- . "❍") (\s . "☐"))
   org-modern-block-fringe nil 
   org-modern-priority
   '((?A . "󱗗")  ;; High
     (?B . "󰐃")  ;; Medium
     (?C . "󰒲")))) ;; Low 

(use-package org-modern-indent
  :ensure (:host github :repo "jdtsmith/org-modern-indent")
  :init
  ;; Add late to org-mode-hook so it runs after org-indent-mode
  (add-hook 'org-mode-hook #'org-modern-indent-mode 90))

(use-package olivetti
  :ensure t
  :diminish olivetti-mode
  :bind (("<left-margin> <mouse-1>" . ignore)
         ("<right-margin> <mouse-1>" . ignore)
         ("C-c {" . olivetti-shrink)
         ("C-c }" . olivetti-expand)
         ("C-c |" . olivetti-set-width))
  :custom
  (olivetti-body-width 0.65)          ; 70% of window width
  (olivetti-minimum-body-width 80)   ; Minimum width in characters
  (olivetti-recall-visual-line-mode-entry-state t)
  :hook
  ((markdown-mode . olivetti-mode)
   (org-mode . olivetti-mode)
   (prog-mode . olivetti-mode))
  :init
  
  (defvar my/olivetti-manual-override nil
    "When non-nil, disables auto olivetti toggling. Can be 'on or 'off.")
  
  (defun my/olivetti-toggle-manual ()
    "Manually toggle olivetti-mode and set override so auto-toggle won't interfere.
Calling again while in override mode turns off the override and resumes auto behavior."
    (interactive)
    (if my/olivetti-manual-override
        ;; Second call: clear override and let auto-toggle take over again
        (progn
          (setq my/olivetti-manual-override nil)
          (my/olivetti-auto-toggle)
          (message "Olivetti: auto mode resumed"))
      ;; First call: toggle and lock it in
      (if olivetti-mode
          (progn (olivetti-mode -1)
                 (setq my/olivetti-manual-override 'off)
                 (message "Olivetti: manually disabled"))
        (progn (olivetti-mode 1)
               (setq my/olivetti-manual-override 'on)
               (message "Olivetti: manually enabled")))))
  
  (defun my/olivetti-auto-toggle ()
    (unless my/olivetti-manual-override
      ;; Only run if which-key popup is NOT active
      ;; (unless (and (featurep 'which-key)
      ;;              (bound-and-true-p which-key--popup-showing))
      (unless (and (featurep 'which-key)
                   (get-buffer " *which-key*")
                   (get-buffer-window " *which-key*"))
        (walk-windows
         (lambda (win)
           (with-current-buffer (window-buffer win)
             (when (derived-mode-p 'text-mode 'prog-mode)
               ;; Check if there is only one regular window (ignoring side windows/minibuffer)
               (if (= 1 (length (window-list-1 nil 'nomini 'visible)))
                   (olivetti-mode 1)
                 (olivetti-mode -1)))))))))
  (add-hook 'window-configuration-change-hook #'my/olivetti-auto-toggle)
  )

(defvar my/notes-dir (expand-file-name "~/Notes")
  "Root directory for Org notes, agenda, and bibliography.")

(unless (file-directory-p my/notes-dir)
  (message "WARNING: Notes directory not found: %s (org-agenda/org-roam/citar disabled until created)"
           my/notes-dir)
  (display-warning 'init
                   (format "Notes directory not found: %s (org-agenda/org-roam/citar will stay disabled until it exists)"
                           my/notes-dir)
                   :warning))

(with-eval-after-load 'org
  (let* ((agenda-dirs (list (expand-file-name "Agenda" my/notes-dir)
                            (expand-file-name "Agent" my/notes-dir)))
         (existing-dirs (seq-filter #'file-directory-p agenda-dirs)))
    (if existing-dirs
        (setq org-agenda-files
              (mapcan (lambda (dir) (directory-files-recursively dir "\\.org$"))
                      existing-dirs))
      (setq org-agenda-files nil)
      (when (file-directory-p my/notes-dir)
        (display-warning 'init
                         (format "Org agenda directories not found: %s" agenda-dirs)
                         :warning))))
  (setq org-agenda-skip-timestamp-if-done t
        org-agenda-skip-deadline-if-done t
        org-agenda-skip-scheduled-if-done t
        org-agenda-skip-scheduled-if-deadline-is-shown t
        org-agenda-skip-timestamp-if-deadline-is-shown t)
  (setq org-agenda-span 1
        org-agenda-start-day "+0d")
  (setq org-agenda-current-time-string "")
  (setq org-agenda-time-grid '((daily) () "" "")))

;; (use-package org-supertag
;;   :ensure (org-supertag :host github :repo "yibie/org-supertag")
;;   :defer t
;;   :init
;;   ;; Index these directories; adjust to preferred note roots.
;;   (setq org-supertag-sync-directories '("~/Notes/"))
;;   :commands
;;   (org-supertag-view-node
;;    org-supertag-query
;;    org-supertag-view-kanban
;;    org-supertag-view-discover
;;    org-supertag-view-chat-open)
;;   :hook
;;   (org-mode . (lambda ()
;;                 (require 'org-supertag)
;;                 (local-set-key (kbd "C-c s n") #'org-supertag-view-node)
;;                 (local-set-key (kbd "C-c s q") #'org-supertag-query)
;;                 (local-set-key (kbd "C-c s k") #'org-supertag-view-kanban)
;;                 (local-set-key (kbd "C-c s d") #'org-supertag-view-discover)
;;                 (local-set-key (kbd "C-c s c") #'org-supertag-view-chat-open)))
;;   :config
;;   ;; Example: custom field type
;;   (setq org-supertag-sync-directories '("~/Notes"))
;;   (setq org-supertag-data  '("~/Notes"))
;;   (setq org-supertag-data-directory "~/Notes/.supertag")
;;   (setq supertag-data-directory "~/Notes/.supertag")
;;   (add-to-list 'org-supertag-field-types
;;                '(rating . (:validator org-supertag-validate-rating
;;                            :formatter org-supertag-format-rating
;;                            :description "Rating (1-5)")))
;; )

(use-package org-roam
  :ensure t
  :commands
  (org-roam-buffer-toggle
   org-roam-node-find
   org-roam-graph
   org-roam-node-insert
   org-roam-capture
   org-roam-dailies-capture-today)
  :custom
  (org-roam-directory (file-truename "~/Notes"))
  :config
  ;; If you're using a vertical completion framework, you might want a more informative completion interface
  (setq org-roam-node-display-template (concat "${title:*} " (propertize "${tags:10}" 'face 'org-tag)))
  (setq org-roam-db-gc-threshold most-positive-fixnum)
  ;; If using org-roam-protocol
  (require 'org-roam-protocol)
  (setq org-roam-capture-templates
        '(
          ;; Plain Template
          ("d" "default" plain "%?"
           :target 
           (
            file+head "Unfiled/${slug}.org"
            "#+TITLE: ${title}
#+filetags: %^{Tags}
#+STARTUP: showall
"
            )
           :unnarrowed t)


	  ("r" "roam-tag" plain "%?"
	   :target 
	   (
	    file+head "TopLevelTopics/${slug}.org"
	    "#+TITLE: ${title}
#+filetags: roam-tag 
#+STARTUP: showall
"
	    )
	   :unnarrowed t)

	  ;; Template for Person
	  ("p" "person" plain "%?"
	   :target 
	   (
	    file+head "People/${slug}.org"                              
	    "
:PROPERTIES:
:ROAM_ALIASES: \"${fullname}\"
:DATE: \"%<%d-%m-%Y-(%H-%M-%S)>\"
:EMAIL: 
:PHONE: 
:COMPANY:  
:FIELD: 
:END:
#+TITLE: ${title}
#+filetags: People
#+OPTIONS: toc:2
#+STARTUP: showall
[[id:1afccf8b-2a17-4704-bbda-1dfe60f05b24][:People:]]
* TABLE OF CONTENTS :toc:
"
	    )
           :unnarrowed t
           )
	  
	  ;; Template for Agenda Board
	  ("a" "Agenda Board" plain "%?"
	   :target 
	   (
	    file+head "Agenda/${slug}.org"                              
	    "
:PROPERTIES:
:ROAM_ALIASES: \"${Project Board}\"
:DATE: \"%<%d-%m-%Y-(%H-%M-%S)>\"
:END:
#+TITLE: ${title}
#+filetags: %^{Tags}
#+STARTUP: showall
#+OPTIONS: toc:2
"
	    )
	   :unnarrowed t
	   )

	  ;; Agenda Task Template
	  ("t" "Agenda Task" entry
	   "* TODO ${Task Name}%?
DEADLINE: %^t
:PROPERTIES:
:DATE: %<%d-%m-%Y-(%H-%M-%S)>
:END:
"
	   :target (file "Agenda/${slug}.org")
	   :unnarrowed t)

	  ("n" "literature note" plain "%?"
	   :target
	   (file+head "%(expand-file-name (or citar-org-roam-subdir \"\\ResearchNotes\") org-roam-directory)/${citar-citekey}.org"
		      "
:PROPERTIES:
:AUTHOR: ${citar-author}
:DATE_PUBLISHED: ${citar-date}
:END:\n
#+TITLE: ${citar-title}
#+filetags: Research %^{Tags}
\n\n"
		      )
	   :unnarrowed t)

          )))

(use-package md-roam
  :after org-roam
  :ensure (:host github :repo "nobiot/md-roam")
  :config
  ;; Enable Org-roam for markdown files
  (setq org-roam-file-extensions '("org" "md"))
  ;; Activate md-roam-mode
  (md-roam-mode 1)
  (if (file-directory-p org-roam-directory)
      (org-roam-db-autosync-mode 1)
    (display-warning 'init
                     (format "Org-roam directory not found: %s (autosync skipped)"
                             org-roam-directory)
                     :warning)))
  ;; (md-roam-file-extension "md")  ; or "markdown"
  ;; Optional: Add markdown capture template
  ;; (add-to-list 'org-roam-capture-templates
  ;;              '("m" "Markdown" plain "" :target
  ;;                (file+head "%<%Y-%m-%dT%H%M%S>.md"
  ;;                           "---\ntitle: ${title}\nid: %<%Y-%m-%dT%H%M%S>\ncategory: \n---\n")
  ;;                :unnarrowed t))
  
  ;; Optional: Enable completion-at-point for Corfu in markdown-mode)

(defun org-roam-buffer-toggle-and-focus ()
  "Toggle the org-roam buffer and switch focus to it."
  (interactive)
  (org-roam-buffer-toggle)
  (let ((roam-buffer (get-buffer "*org-roam*")))
    (when (and roam-buffer (not (eq (current-buffer) roam-buffer)))
      (pop-to-buffer roam-buffer))))

(use-package consult-org-roam
  :ensure t
  :after org-roam
  :init
  ;; Activate the minor mode
  (consult-org-roam-mode 1)
  :config
  ;; Use SETQ to set variables, not call them as functions
  (setq consult-org-roam-grep-func #'consult-ripgrep)
  (setq consult-org-roam-buffer-narrow-key ?r)
  (setq consult-org-roam-buffer-after-buffers t)
  
  ;; Eventually suppress previewing for certain functions
  (consult-customize
   consult-org-roam-find-by-title
   consult-org-roam-file-find      
   consult-org-roam-backlinks       
   consult-org-roam-forward-links
   :preview-key "M-.")
  :bind
  ("C-c n e" . consult-org-roam-file-find)
  ("C-c n b" . consult-org-roam-backlinks)
  ("C-c n B" . consult-org-roam-backlinks-recursive)
  ("C-c n l" . consult-org-roam-forward-links)
  ("C-c n r" . consult-org-roam-search))

(defun consult-org-roam-find-by-title ()
  "Find an Org Roam node by searching titles only."
  (interactive)
  (unless (bound-and-true-p org-roam-db-autosync-mode)
    (require 'org-roam)
    (org-roam-db-autosync-mode 1))
  (let ((org-roam-node-display-template "${title}"))
    (org-roam-node-visit (consult-org-roam-node-read))))

(cl-defun org-roam-tag-node-insert(&optional filter-fn &key templates info)
  "Insert org-roam link with description wrapped in colons."
  (interactive)
  (unwind-protect
      (atomic-change-group
        (let* (region-text
               beg end
               (_ (when (region-active-p)
                    (setq beg (set-marker (make-marker) (region-beginning)))
                    (setq end (set-marker (make-marker) (region-end)))
                    (setq region-text (org-link-display-format 
                                       (buffer-substring-no-properties beg end)))))
               (node (org-roam-node-read region-text filter-fn))
               (description (or region-text
				(org-roam-node-formatted node))))
          (if (org-roam-node-id node)
              (progn
                (when region-text
                  (delete-region beg end)
                  (set-marker beg nil)
                  (set-marker end nil))
                (let ((id (org-roam-node-id node)))
                  (insert (concat "" (org-link-make-string
                                      (concat "id:" id)
                                      (concat "  :" description ":  "))
                                  "  "))  ; Add colons here
                  (run-hook-with-args 'org-roam-post-node-insert-hook
                                      id
                                      description)))
            (org-roam-capture-
             :node node
             :info info
             :templates templates
             :props (append
                     (when (and beg end) 
                       (list :region (cons beg end)))
                     (list :link-description description
                           :finalize 'insert-link))))))
    (deactivate-mark)))
;; (advice-add 'org-roam-node-insert :override #'org-roam-node-insert-custom)

;; (defun my/navigate-note (arg &optional node choices)
;;   "Navigate notes by link. With universal ARG tries to use only to navigate the tags of the current note. Optionally takes a selected NOTE and filepaths CHOICES."
;;   (interactive "P")
;;   (let* ((depth (if (numberp arg) arg 1))
;;          (choices
;;           (or choices
;;               (when arg
;;                 (-map #'org-roam-backlink-target-node (org-roam-backlinks-get (org-roam-node-from-id (or (ignore-errors (org-roam-node-id node))
;;                                                                                                          (org-id-get-create))))))))
;;          (all-notes (org-roam-node--completions))
;;          (completions
;;           (or (--filter (-contains-p choices (cdr it)) all-notes) all-notes))
;;          (next-node
;;           ;; taken from org-roam-node-read
;;           (let* ((nodes completions)
;;                  (node (completing-read
;;                         "Node: "
;;                         (lambda (string pred action)
;;                           (if (eq action 'metadata)
;;                               '(metadata
;;                                 (annotation-function . (lambda (title)
;;                                                          (funcall org-roam-node-annotation-function
;;                                                                   (get-text-property 0 'node title))))
;;                                 (category . org-roam-node))
;;                             (complete-with-action action nodes string pred))))))
;;             (or (cdr (assoc node nodes))
;;                 (org-roam-node-create :title node)))
;;           )
;;          )
;;     (if (equal node next-node)
;;         (org-roam-node-visit node)
;;       (my/navigate-note nil next-node (cons next-node (-map #'org-roam-backlink-source-node (org-roam-backlinks-get next-node)))))))

(use-package org-roam-ql
  :ensure t
  :after (org-roam))



(use-package org-noter
  :ensure t
  :defer t
  :commands (org-noter)
  :config
  (setq org-noter-notes-search-path '("~/Notes/ResearchNotes"))
  (setq org-noter-highlight-selected-text t)
)

(use-package org-roam-ui
  :ensure (:host github :repo "org-roam/org-roam-ui" :branch "main" :files ("*.el" "out"))
  :after org-roam
  ;;         normally we'd recommend hooking orui after org-roam, but since org-roam does not have
  ;;         a hookable mode anymore, you're advised to pick something yourself
  ;;         if you don't care about startup time, use
  ;;  :hook (after-init . org-roam-ui-mode)
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start nil)
  )

(use-package org-transclusion
  :ensure t
  :after org
  :hook (org-mode . org-transclusion-mode)
  )

(use-package org-fragtog
  :ensure t
  :after org
  :hook (org-mode . org-fragtog-mode))

;; (require 'ansi-color)

;; (defun my-ansi-colorize-buffer ()
;;   (ansi-color-apply-on-region (point-min) (point-max)))

;; (add-hook 'org-babel-after-execute-hook
;;           (lambda ()
;;             (when (eq major-mode 'org-mode)
;;               (save-excursion
;;                 (goto-char (org-babel-where-is-src-block-result nil nil))
;;                 (when (looking-at org-babel-result-regexp)
;;                   (let ((beg (match-end 0))
;;                         (end (org-babel-result-end)))
;;                     (ansi-color-apply-on-region beg end)))))))

(use-package org-appear
  :ensure t
  :after org
  :hook
  (org-mode . org-appear-mode)
  :custom
  (org-appear-autolinks t))

;; (use-package org-kanban
;;   :ensure t
;;   :after org
;;   :commands (org-kanban/initialize
;;              org-kanban/initialize-at-end
;;              org-kanban/shift)
;;   :config
;;   ;; Optional: Set mirrored to nil if you want the board the other way around
;;   (setq org-kanban/mirrored nil)
;;   )

;; (use-package org-caldav
;;   :ensure t
;;   :config
;;   (setq org-caldav-url "https://nextcloud.amber-forge.party/remote.php/dav/calendars/YOUR-USERNAME")
;;   (setq org-caldav-calendar-id "personal")
;;   (setq org-caldav-inbox "~/org/gtd/inbox.org")
;;   (setq org-caldav-files '("~/org/gtd/tasks.org" "~/org/gtd/homework.org"))
;;   (setq org-icalendar-timezone "America/Toronto")
;;   (setq org-caldav-save-directory "~/.cache/org-caldav/")
;;   (setq org-caldav-backup-file "~/.cache/org-caldav-backup.org")
;;   (setq org-caldav-show-sync-results nil)
;;   (unless (file-exists-p org-caldav-save-directory)
;;     (make-directory org-caldav-save-directory t)))



(use-package markdown-mode
  :ensure t
  :mode ("README\\.md\\'" . gfm-mode)
  :hook (markdown-mode . (lambda () (setq markdown-hide-markup t)))
  :init (setq markdown-command "multimarkdown")
  :bind (:map markdown-mode-map
         ("C-c C-e" . markdown-do)))

(use-package which-key
  :ensure t
  :init
  (which-key-mode 1)
  :config
  (setq which-key-side-window-location 'bottom
        which-key-sort-order #'which-key-key-order-alpha
        which-key-sort-uppercase-first nil
        which-key-add-column-padding 1
        which-key-max-display-columns nil
        which-key-min-display-lines 6
        which-key-side-window-slot -10
        which-key-side-window-max-height 0.25
        which-key-idle-delay 0.8
        which-key-max-description-length 25
        which-key-allow-imprecise-window-fit nil 
        which-key-separator " → " ))

(use-package spacious-padding
  :ensure t
  :config
  (setq spacious-padding-widths
	'(;; Adjust other padding values as you see fit
          :internal-border-width 15
          :header-line-width 4
          :mode-line-width 6
          :tab-width 4
          :scroll-bar-width 4
          ;; Set the divider width to 1 to make it visible
          :right-divider-width 10
          ))
  (spacious-padding-mode 1)
  (define-key global-map (kbd "<f8>") #'spacious-padding-mode)
  )

(defun my/prettify-symbols-setup ()

  ;; Drawers
  (push '(":PROPERTIES:" . "") prettify-symbols-alist)
  (push '(":ROAM_ALIASES:" . "") prettify-symbols-alist)
  (push '(":ID:" . "") prettify-symbols-alist)
  (push '(":DATE:" . "") prettify-symbols-alist)
  (push '(":DATE_PUBLISHED:" . "") prettify-symbols-alist)
  (push '(":EMAIL:" . "󰇮") prettify-symbols-alist)
  (push '(":COMPANY:" . "") prettify-symbols-alist)
  (push '(":ORGANIZATION:" . "") prettify-symbols-alist)
  (push '(":FIELD:" . "󱈹") prettify-symbols-alist)
  (push '(":PHONE:" . "󰏲") prettify-symbols-alist)
  (push '(":AUTHOR:" . "") prettify-symbols-alist)
  (push '(":ROAM_REFS:" . "") prettify-symbols-alist)
  (push '(":PRIORITY:" . "󰁝") prettify-symbols-alist)
  (push '(":END:" . "") prettify-symbols-alist)
  (push '(":RESULTS:" . "") prettify-symbols-alist)
  ;; Tags
  (push '(":projects:" . "  Projects") prettify-symbols-alist)
  (push '(":work:"     . "  Work") prettify-symbols-alist)
  (push '(":inbox:"    . "  Inbox") prettify-symbols-alist)
  (push '(":task:"     . "  Task") prettify-symbols-alist)
  (push '(":thesis:"   . "  Thesis") prettify-symbols-alist)
  (push '(":learn:"    . "  Learn") prettify-symbols-alist)
  (push '(":code:"     . "  Code") prettify-symbols-alist)

  (set-face-attribute 'org-drawer nil :height 1.3)
  (set-face-attribute 'org-special-keyword nil :height 1.3)
  (prettify-symbols-mode))

(add-hook 'org-mode-hook        #'my/prettify-symbols-setup)
(add-hook 'org-agenda-mode-hook #'my/prettify-symbols-setup)

(use-package svg-lib
  :ensure t
  :defer t
  )

(use-package svg-tag-mode
  :ensure t
  :hook (org-mode . svg-tag-mode)
  :config
  (setq svg-tag-tags
        '(("\\[\\[id:[^]]+\\]\\[\\(:[^]:]+:\\)\\]\\]" . 
           ;; '(("\\[\\[id:[^]]+\\]\\[:\\([^]:]+\\):\\]\\]" . 
           ((lambda (tag)
              (svg-tag-make tag
			    :beg 1
                            :end -1
                            :face 'org-tag
                            :margin 0
                            :radius 0
                            :padding 0)))))))

(add-hook 'server-after-make-frame-hook
          (lambda ()
            (with-eval-after-load 'svg-lib
              (setq svg-lib-style-default (svg-lib-style-compute-default)))))

(use-package pulsar
  :ensure t
  :config
  (pulsar-global-mode)
  :custom
  (pulsar-pulse t)
  (pulsar-delay 0.01)
  (pulsar-iterations 20)
  (pulsar-face 'evil-ex-lazy-highlight)
  (pulsar-pulse-functions
   '(ace-window
     other-window
     evil-scroll-down
     evil-yank
     evil-yank-line
     evil-delete
     evil-scroll-up
     my-evil-scroll-up-and-center
     my-evil-scroll-down-and-center
     evil-delete-line
     evil-jump-item
     flymake-goto-next-error
     flymake-goto-prev-error
     diff-hl-next-hunk
     diff-hl-previous-hunk))
  )

(use-package winpulse
  :ensure (:host github :repo "xenodium/winpulse")
  :config
  (winpulse-mode +1)
  :init
  (setq winpulse-duration 0.15)
  )

(use-package nerd-icons
  :ensure t)

(use-package nerd-icons-completion
  :ensure t
  :after marginalia
  :config
  (add-hook 'marginalia-mode-hook #'nerd-icons-completion-marginalia-setup))

(use-package nerd-icons-corfu
  :ensure t
  :after corfu
  :config
  (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))

(use-package nerd-icons-dired
  :ensure t
  :hook
  (dired-mode . nerd-icons-dired-mode))

(use-package scroll-on-jump
    :after evil
    :ensure t
    :config
    (setq scroll-on-jump-duration 0.25 
          scroll-on-jump-smooth t
          scroll-on-jump-curve 'smooth-out
          scroll-on-jump-curve-power 4.0)
      (scroll-on-jump-advice-add evil-undo)
      (scroll-on-jump-advice-add evil-redo)
      (scroll-on-jump-advice-add evil-jump-item)
      (scroll-on-jump-advice-add evil-jump-forward)
      (scroll-on-jump-advice-add evil-jump-backward)
      (scroll-on-jump-advice-add evil-ex-search-next)
      (scroll-on-jump-advice-add evil-ex-search-previous)
      (scroll-on-jump-advice-add evil-forward-paragraph)
      (scroll-on-jump-advice-add evil-backward-paragraph)
      (scroll-on-jump-advice-add evil-goto-mark)
      (scroll-on-jump-with-scroll-advice-add evil-goto-line)
      (scroll-on-jump-with-scroll-advice-add evil-scroll-down)
      (scroll-on-jump-with-scroll-advice-add evil-scroll-up)
      (scroll-on-jump-with-scroll-advice-add evil-scroll-line-to-center)
      (scroll-on-jump-with-scroll-advice-add evil-scroll-line-to-top)
      (scroll-on-jump-with-scroll-advice-add evil-scroll-line-to-bottom)
)

(use-package symbol-overlay
  :ensure t
  :config
  (setq symbol-overlay-idle-time 0.2)
  (set-face-background 'symbol-overlay-default-face "#694b35")
  (define-globalized-minor-mode global-symbol-overlay-mode
    symbol-overlay-mode symbol-overlay-mode)
  (global-symbol-overlay-mode 1))

(use-package vertico
  :ensure t
  :init
  (vertico-mode)

  ;; Different scroll margin
  ;; (setq vertico-scroll-margin 0)

  ;; Show more candidates
  (setq vertico-count 10)

  ;; Grow and shrink the Vertico minibuffer
  (setq vertico-resize t
        ;; Optionally enable cycling for `vertico-next' and `vertico-previous'.
        vertico-cycle t))

;;Deletes the entire word instead of subwords
(with-eval-after-load 'vertico
  (require 'vertico-directory)
  (define-key vertico-map (kbd "C-<backspace>") #'vertico-directory-delete-word))

(use-package marginalia
  :ensure t
  ;; Bind `marginalia-cycle' locally in the minibuffer. To make the binding
  ;; available in the *Completions* buffer, add it to the
  ;; `completion-list-mode-map'.
  :bind (:map minibuffer-local-map
              ("M-A" . marginalia-cycle))
  ;; The :init section is always executed.
  :init
  (marginalia-mode)
  )

(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic))
  (setq completion-category-defaults nil)
  (setq completion-category-overrides 
        '((file (styles partial-completion orderless))
          (lsp-capf (styles orderless)))))

(use-package prescient
  :ensure t
  :config
  (prescient-persist-mode))

(use-package vertico-prescient
 :ensure t
  :after vertico
  :config
  (vertico-prescient-mode))

(use-package consult
  :ensure t
  ;; Enable automatic preview at point in the *Completions* buffer. This is
  ;; relevant when you use the default completion UI.
  :hook (completion-list-mode . consult-preview-at-point-mode)

  ;; The :init configuration is always executed (Not lazy)
  :init

  ;; Tweak the register preview for `consult-register-load',
  ;; `consult-register-store' and the built-in commands.  This improves the
  ;; register formatting, adds thin separator lines, register sorting and hides
  ;; the window mode line.
  (advice-add #'register-preview :override #'consult-register-window)
  (setq register-preview-delay 0.5)

  ;; Use Consult to select xref locations with preview
  (setq xref-show-xrefs-function #'consult-xref
        xref-show-definitions-function #'consult-xref)

  ;; Configure other variables and modes in the :config section,
  ;; after lazily loading the package.
  :config

  ;; Optionally configure preview. The default value
  ;; is 'any, such that any key triggers the preview.
  ;; (setq consult-preview-key 'any)
  ;; (setq consult-preview-key "M-.")
  ;; (setq consult-preview-key '("S-<down>" "S-<up>"))
  ;; For some commands and buffer sources it is useful to configure the
  ;; :preview-key on a per-command basis using the `consult-customize' macro.
  ;; (setq consult-buffer-sources '(consult--source-buffer))
  (consult-customize
   consult-theme :preview-key '(:debounce 0.1 any)
   consult-ripgrep consult-git-grep consult-grep consult-man
   consult-bookmark consult-recent-file consult-xref
   consult--source-bookmark consult--source-file-register
   consult--source-recent-file consult--source-project-recent-file
   :preview-key "M-."
   ;;:preview-key '(:debounce 0.4 any)
   )
  ;; (setq consult-preview-key (kbd "M-."))
  ;; Optionally configure the narrowing key.
  ;; Both < and C-+ work reasonably well.
  (setq consult-narrow-key "<") ;; "C-+"
  
  ;; Optionally make narrowing help available in the minibuffer.
  ;; You may want to use `embark-prefix-help-command' or which-key instead.
  ;; (keymap-set consult-narrow-map (concat consult-narrow-key " ?") #'consult-narrow-help)
  )

(defun consult-fd-windows ()
  "Run consult-fd searching from home directory."
  (interactive)
  (let ((default-directory "/mnt/c/Users"))
    (consult-fd)))

(defun consult-find-home ()
  "Run consult-fd searching from home directory."
  (interactive)
  (let ((default-directory "~/"))
    (consult-find)))

(use-package consult-omni
  :ensure (consult-omni :type git :host github :repo "armindarvish/consult-omni" :branch "main" :files (:defaults "sources/*.el"))
  :after consult
  :config
  ;; Load Sources Core code
  (require 'consult-omni-sources)
  ;; Load Embark Actions
  (require 'consult-omni-embark)
  ;; Only load brave-auto-suggest source
  (require 'consult-omni-brave-autosuggest)
  ;;; Set your shorthand favorite interactive command
  (setq consult-omni-default-interactive-command #'consult-omni-brave-autosuggest))

(use-package embark
  :ensure t
  :bind
  (("C-." . embark-act)         ;; pick some comfortable binding
   ("C-;" . embark-dwim)        ;; good alternative: M-.
   ("C-h B" . embark-bindings)) ;; alternative for `describe-bindings'

  :init

  ;; Optionally replace the key help with a completing-read interface
  (setq prefix-help-command #'embark-prefix-help-command)

  ;; Show the Embark target at point via Eldoc. You may adjust the
  ;; Eldoc strategy, if you want to see the documentation from
  ;; multiple providers. Beware that using this can be a little
  ;; jarring since the message shown in the minibuffer can be more
  ;; than one line, causing the modeline to move up and down:

  ;; (add-hook 'eldoc-documentation-functions #'embark-eldoc-first-target)
  ;; (setq eldoc-documentation-strategy #'eldoc-documentation-compose-eagerly)

  ;; Add Embark to the mouse context menu. Also enable `context-menu-mode'.
  ;; (context-menu-mode 1)
  ;; (add-hook 'context-menu-functions #'embark-context-menu 100)

  :config

  ;; Hide the mode line of the Embark live/completions buffers
  (add-to-list 'display-buffer-alist
               '("\\`\\*Embark Collect \\(Live\\|Completions\\)\\*"
                 nil
                 (window-parameters (mode-line-format . none)))))

;; Consult users will also want the embark-consult package.
(use-package embark-consult
  :ensure t ; only need to install it, embark loads it after consult if found
  :hook
  (embark-collect-mode . consult-preview-at-point-mode))

(use-package ghostel
  :ensure (:host github :repo "dakra/ghostel")
  :commands (ghostel)
  :custom
  (ghostel-keymap-exceptions
   '("C-c" "C-x" "C-u" "C-h" "M-x" "M-:" "C-\\"
     "C-w" "M-o" "M-h" "M-j" "M-k" "M-l"))
  :bind
  (:map ghostel-mode-map
        ("M-h" . evil-window-left)
        ("M-j" . evil-window-down)
        ("M-k" . evil-window-up)
        ("M-l" . evil-window-right)
        ("M-o" . ace-window)
        ("C-c f" . ghostel-find-file-at-point))
  :hook ((ghostel-mode . (lambda () (display-line-numbers-mode 0)))))

(use-package evil-ghostel
  :ensure (:host github :repo "dakra/ghostel" :files ("extensions/evil-ghostel/*.el"))
  :after (ghostel evil)
  :custom
  (evil-ghostel-initial-state 'insert)
  (evil-ghostel-escape 'auto)
  :hook (ghostel-mode . evil-ghostel-mode)
  :config
  (evil-define-key* 'insert ghostel-mode-map
    (kbd "C-w") evil-window-map
    (kbd "C-S-z") #'ghostel-copy-mode))

(use-package dirvish
  :ensure t
  :after evil
  ;; :init (dirvish-override-dired-mode)
  )

(use-package grease
  :ensure (:host github :repo "mwac-dev/grease.el")
  :commands (grease-open grease-toggle grease-here)
  ;; Icons are enabled by default if nerd-icons is available
  ;; Sorting defaults to 'type (directories first, then files)
  ;; Hidden files are hidden by default
  )

(defun my/find-file-open-dir-in-grease (orig-fn filename &optional wildcards)
  "Open local directories in grease instead of dired."
  (if (and (stringp filename)
           (not (file-remote-p filename))
           (file-directory-p filename))
      (grease-open filename)
    (funcall orig-fn filename wildcards)))

(advice-add 'find-file :around #'my/find-file-open-dir-in-grease)

;; Nix integration
(use-package nix-ts-mode
  :ensure t
  :mode "\\.nix\\'"
)

(use-package nix-mode
  :ensure t
  :defer t
)

(use-package ess
  :ensure t
)

(use-package dart-mode
  :ensure t
  :mode "\\.dart\\'")

(use-package flutter
  :ensure t
  :after dart-mode
  :bind (:map dart-mode-map
              ("C-M-x" . #'flutter-run-or-hot-reload))
)

(use-package kdl-mode
  :ensure t
  :mode "\\.kdl\\'")

;; Rust (built-in Emacs 30 tree-sitter mode + Cargo transient helper)
(use-package rust-ts-mode
  :ensure nil
  :mode "\\.rs\\'")

(use-package cargo-transient
  :ensure t
  :commands (cargo-transient))

;; Go (built-in Emacs 30 tree-sitter mode)
(use-package go-ts-mode
  :ensure nil
  :mode "\\.go\\'"
  :hook (go-ts-mode . (lambda ()
                        (setq-local tab-width 4)
                        (setq-local go-ts-mode-indent-offset 4))))

;; Max tree-sitter syntax highlighting (level 4 enables property/variable/parameter/bracket faces,
;; which nix-ts-mode puts in level 4 so Nix files and Org-babel Nix blocks actually get full colors)
(setq treesit-font-lock-level 4)

(use-package treesit-auto
  :custom
  (treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode)
)

(use-package flycheck
  :ensure t
  :hook ((prog-mode . flycheck-mode)
         (sh-mode . flycheck-mode)
         (bash-ts-mode . flycheck-mode)
         (yaml-mode . flycheck-mode)
         (yaml-ts-mode . flycheck-mode))
  :custom
  (flycheck-emacs-lisp-load-path 'inherit))

(use-package yasnippet
  :ensure t
  :hook (prog-mode . yas-minor-mode)
  :config
  (yas-reload-all)
  ;; (yas-global-mode 1)
  )

(use-package yasnippet-snippets
  :ensure (:host github :repo "AndreaCrotti/yasnippet-snippets")
  :after yasnippet)

;; Completion frontend: Corfu (used for LSP completion-at-point)
;; Diagnostics: Flycheck (with LSP diagnostics + add-on linters like ruff / golangci-lint / clippy)
;; Formatting: automatic LSP format-on-save (+ organize-imports for Go), with Apheleia available on demand
(use-package lsp-mode
  :ensure t
  :commands (lsp lsp-deferred)
  :hook ((python-mode . lsp-deferred)
         (python-ts-mode . lsp-deferred)
         (rust-ts-mode . lsp-deferred)
         (rust-mode . lsp-deferred)
         (go-ts-mode . lsp-deferred)
         (go-mode . lsp-deferred)
         (nix-ts-mode . lsp-deferred)
         (nix-mode . lsp-deferred)
         (dart-mode . lsp-deferred)
         (typescript-ts-mode . lsp-deferred)
         (tsx-ts-mode . lsp-deferred)
         (js-ts-mode . lsp-deferred)
         (csharp-ts-mode . lsp-deferred)
         (csharp-mode . lsp-deferred)
         (ess-r-mode . lsp-deferred)
         (bash-ts-mode . lsp-deferred)
         (sh-mode . lsp-deferred)
         (yaml-ts-mode . lsp-deferred)
         (yaml-mode . lsp-deferred)
         (json-ts-mode . lsp-deferred)
         (LaTeX-mode . lsp-deferred)
         (latex-mode . lsp-deferred)
         (lsp-completion-mode . my/lsp-corfu-setup)
         (lsp-mode . lsp-enable-which-key-integration)
         (lsp-mode . my/lsp-leader-keys))
  :custom
  (lsp-completion-provider :none) ;; Corfu handles completion UI
  (lsp-diagnostics-provider :flycheck)
  (lsp-enable-symbol-highlighting t)
  (lsp-headerline-breadcrumb-enable nil)
  (lsp-inlay-hint-enable t)
  (lsp-idle-delay 0.3)
  (lsp-log-io nil)
  ;; Prefer csharp-ls over omnisharp and basedpyright+ruff over pyls/pylsp
  (lsp-disabled-clients '(omnisharp pyls pylsp))
  ;; Nix (nil)
  (lsp-nix-nil-formatter ["nixfmt"])
  ;; Rust (rust-analyzer + clippy linting)
  (lsp-rust-server 'rust-analyzer)
  (lsp-rust-analyzer-cargo-watch-command "clippy")
  (lsp-rust-analyzer-check-all-targets t)
  (lsp-rust-analyzer-display-chaining-hints t)
  (lsp-rust-analyzer-display-parameter-hints t)
  ;; Go (gopls + staticcheck + gofumpt)
  (lsp-go-use-gofumpt t)
  (lsp-go-analyses '((unusedparams . t)
                     (shadow . t)
                     (nilness . t)
                     (unusedwrite . t)
                     (useany . t)))
  :init
  (defun my/lsp-corfu-setup ()
    "Wrap `lsp-completion-at-point' with `cape-capf-buster' for reliable Corfu + Orderless filtering."
    (when (fboundp 'cape-capf-buster)
      (setq-local completion-at-point-functions
                  (list (cape-capf-buster #'lsp-completion-at-point)))))
  :config
  (defun my/lsp-format-before-save ()
    "Format buffer (and organize Go imports) via LSP before saving."
    (when (and (bound-and-true-p lsp-mode)
               (not (bound-and-true-p apheleia-mode)))
      (condition-case err
          (progn
            (when (derived-mode-p 'go-mode 'go-ts-mode)
              (ignore-errors (lsp-organize-imports)))
            (when (lsp-feature? "textDocument/formatting")
              (lsp-format-buffer)))
        (error (message "LSP format skipped: %s" (error-message-string err))))))
  (add-hook 'before-save-hook #'my/lsp-format-before-save)

  (defun my/lsp-leader-keys ()
    (general-define-key
     :states '(normal visual)
     :keymaps 'local
     :prefix "SPC"
     "l r" '(lsp-rename :wk "Rename")
     "l c" '(lsp-execute-code-action :wk "Code Action")
     "l =" '(lsp-format-buffer :wk "Format Buffer")
     "l F" '(apheleia-format-buffer :wk "Apheleia Format")
     "l o" '(lsp-organize-imports :wk "Organize Imports")
     "l d" '(lsp-ui-doc-show :wk "Doc Show")
     "l D" '(lsp-ui-doc-glance :wk "Doc Glance")
     "l R" '(lsp-workspace-restart :wk "Restart LSP")
     "l f" '(lsp-ui-doc-focus-frame :wk "Doc Focus")
     "l u" '(lsp-ui-doc-unfocus-frame :wk "Doc Unfocus")
     "l h" '(lsp-ui-doc-hide :wk "Doc Hide")
     "l e" '(flycheck-list-errors :wk "List Diagnostics")
     "l i" '(lsp-inlay-hints-mode :wk "Toggle Inlay Hints")
     "l C" '(cargo-transient :wk "Cargo Menu"))
    (general-define-key
     :states 'normal
     :keymaps 'local
     "g d" #'lsp-find-definition
     "g r" #'lsp-find-references
     "g i" #'lsp-find-implementation
     "g t" #'lsp-find-type-definition
     "K"   #'lsp-ui-doc-glance)))

(use-package lsp-ui
  :ensure t
  :after lsp-mode
  :custom
  (lsp-ui-doc-show-with-cursor nil)
  (lsp-ui-doc-show-with-mouse nil))

;; Optional external formatter (prettier, shfmt, nixfmt, etc.) on demand
(use-package apheleia
  :ensure t
  :commands (apheleia-mode apheleia-format-buffer))

;; Python (basedpyright + built-in lsp-ruff add-on when `ruff` is installed)
(use-package lsp-pyright
  :ensure t
  :after lsp-mode
  :custom
  (lsp-pyright-langserver-command "basedpyright")
  (lsp-pyright-type-checking-mode "standard")
  (lsp-pyright-use-library-code-for-types t))

;; Dart / Flutter
(use-package lsp-dart
  :ensure t
  :after lsp-mode
  :custom
  (lsp-dart-project-root-detection-files ["pubspec.yaml" "pubspec.yml"]))

(use-package lsp-bridge
  :ensure (lsp-bridge :type git
                      :host github :repo "manateelazycat/lsp-bridge"
                      :files (:defaults "*.el" "*.py" "acm" "core" "langserver" "multiserver" "resources")
                      :build (:not compile))
  :hook ((org-mode . my/org-lsp-bridge-setup))
  :init
  (setq lsp-bridge-user-langserver-dir
        (expand-file-name "~/.dotfiles/emacs/lsp-bridge-config/langserver")
        lsp-bridge-user-multiserver-dir
        (expand-file-name "~/.dotfiles/emacs/lsp-bridge-config/multiserver")
        lsp-bridge-enable-auto-import t
        lsp-bridge-enable-diagnostics nil
        lsp-bridge-enable-signature-help nil
        lsp-bridge-enable-hover-diagnostic nil
        lsp-bridge-enable-auto-format-code nil
        lsp-bridge-enable-completion-in-minibuffer nil
        lsp-bridge-enable-org-babel t   ;; enable completion in org-babel src blocks
        lsp-bridge-use-popup t
        lsp-bridge-python-lsp-server "basedpyright"
        lsp-bridge-nix-lsp-server "nil"
        lsp-bridge-csharp-lsp-server "csharp-ls"
        acm-enable-jupyter t
        acm-enable-yas t
        acm-enable-org-roam t
        acm-enable-elisp t)
  (defun my/org-lsp-bridge-setup ()
    "Enable lsp-bridge in Org while disabling Corfu so ACM and Corfu don't clash."
    (when (bound-and-true-p corfu-mode)
      (corfu-mode -1))
    (lsp-bridge-mode 1))
  :config
  (add-to-list 'lsp-bridge-multi-lang-server-mode-list '(LaTeX-mode . "latex_ltex2")))

;; Org-babel language mappings (values are mode names WITHOUT the `-mode` suffix)
(with-eval-after-load 'org
  (add-to-list 'org-src-lang-modes '("jupyter-python" . python))
  (add-to-list 'org-src-lang-modes '("jupyter-R" . ess-r))
  (add-to-list 'org-src-lang-modes '("nix" . nix-ts))
  (add-to-list 'org-src-lang-modes '("rust" . rust-ts))
  (add-to-list 'org-src-lang-modes '("go" . go-ts)))

(with-eval-after-load 'lsp-bridge
  (require 'acm-backend-elisp)
  (setq acm-enable-elisp t))

(use-package corfu
  :ensure t
  :custom
  (corfu-cycle t)
  (corfu-auto t)
  (corfu-auto-delay 0.0)
  (corfu-quit-at-boundary 'separator)
  (corfu-auto-prefix 2)
  :bind
  (:map corfu-map
   ("C-n"   . corfu-next)
   ("C-p"   . corfu-previous)
   ("TAB"   . corfu-next)       ; tab to cycle forward
   ("<tab>" . corfu-next)
   ("RET"   . corfu-insert)
   ("M-SPC" . corfu-insert-separator)  ; insert orderless separator
   ("M-d"   . corfu-info-documentation) ; show docs for candidate
   ("M-l"   . corfu-info-location)      ; jump to definition of candidate
   ("C-g"   . corfu-quit))
  :init
  (global-corfu-mode 1)
  (corfu-popupinfo-mode 1))

(use-package cape
  :ensure t
  :after corfu
  :init
  (setopt text-mode-ispell-word-completion nil)
  (setq completion-at-point-functions
        (delq 'ispell-completion-at-point completion-at-point-functions))
  :config
  ;; Add cape-dict for dictionary completions
  (add-hook 'completion-at-point-functions 'cape-dict))

(use-package indent-bars
  :ensure t
  :custom
  (indent-bars-no-descend-lists 'skip) ; prevent extra bars in nested lists + skip intermediate bars
  (indent-bars-treesit-support t)
  (indent-bars-prefer-character t)
  (indent-bars-treesit-ignore-blank-lines-types '("module"))
  (indent-bars-treesit-scope
   '((python function_definition class_definition for_statement
             if_statement with_statement while_statement)
     (rust function_item struct_item enum_item impl_item trait_item
           for_expression while_expression if_expression match_expression)
     (go function_declaration method_declaration type_declaration
         for_statement if_statement switch_statement select_statement)
     (typescript function_declaration class_declaration method_definition
                 if_statement for_statement)
     (tsx function_declaration class_declaration method_definition
          if_statement for_statement jsx_element)
     (javascript function_declaration class_declaration method_definition
                 if_statement for_statement)
     (nix attrset_expression let_expression function_expression)
     (c_sharp class_declaration method_declaration namespace_declaration
              if_statement for_statement foreach_statement)))
  :hook ((prog-mode) . my/indent-bars-maybe-enable)
  :init
  (defun my/indent-bars-maybe-enable ()
    "Enable `indent-bars-mode' only in real buffers, not hidden fontification buffers.
Running `indent-bars-mode' inside Org's hidden ` *org-src-fontification:*'
buffers hijacks `font-lock-fontify-region-function' (`indent-bars--fontify')
and breaks native Org-babel syntax highlighting after the first src block."
    (unless (string-prefix-p " " (buffer-name))
      (indent-bars-mode 1))))

;; Also keep other UI/lint minor modes out of hidden Org fontification buffers
(dolist (fn '(flycheck-mode olivetti-mode git-gutter-mode outline-indent-minor-mode))
  (advice-add fn :around
              (lambda (orig &rest args)
                (unless (string-prefix-p " " (buffer-name))
                  (apply orig args)))))

;; (use-package jupyter
;;   :ensure t
;;   :after org
;;   :defer t
;;   :init
;;   (require 'ob-jupyter)
;;   (setenv "jupyter_runtime_dir" (expand-file-name "~/.local/share/jupyter/runtime"))
;;   (setenv "jupyter_data_dir" (expand-file-name "~/.local/share/jupyter"))
;;   (setq org-babel-default-header-args:jupyter-r '((:session . "r")
;;                                                   (:kernel . "ir")
;;                                                   (:exports . "both")
;;                                                   (:results . "output")))
;;   :config
;;   (setq org-confirm-babel-evaluate nil
;;         org-src-fontify-natively t
;;         org-src-tab-acts-natively t
;;         org-src-preserve-indentation t)
;;   )



;; (use-package jupyter
;;   :ensure t
;;   :after org               ;; load only after org is loaded
;;   :defer t                 ;; don't load at startup even after org is loaded
;;   :init                    ;; runs before jupyter is loaded (but after org, due to :after)
;;   (setenv "JUPYTER_RUNTIME_DIR" (expand-file-name "~/.local/share/jupyter/runtime"))
;;   (setenv "JUPYTER_DATA_DIR" (expand-file-name "~/.local/share/jupyter"))
;;   (setq org-babel-default-header-args:jupyter-R '((:session . "R")
;;                                                   (:kernel . "ir")
;;                                                   (:exports . "both")
;;                                                   (:results . "output")))
;;   :config                   ;; runs when jupyter is actually loaded
;;   (require 'ob-jupyter)     ;; now safe to require
;;   (setq org-confirm-babel-evaluate nil
;;         org-src-fontify-natively t
;;         org-src-tab-acts-natively t
;;         org-src-preserve-indentation t)
;;   (org-babel-do-load-languages
;;    'org-babel-load-languages
;;    '((emacs-lisp . t)
;;      (python . t)
;;      (shell . t)
;;      (R . t)
;;      (jupyter . t)))
;;   (org-babel-jupyter-aliases-from-kernelspecs))

(with-eval-after-load 'org
  (with-eval-after-load 'jupyter
    (org-babel-do-load-languages
     'org-babel-load-languages
     '((emacs-lisp . t)
       (python . t)
       (shell . t)
       (r . t)
       (jupyter . t)
       ))
    (org-babel-jupyter-aliases-from-kernelspecs)))

(use-package rainbow-delimiters
  :ensure t
  :hook (prog-mode . rainbow-delimiters-mode))

(use-package kirigami
  :ensure   (:host github :repo "jamescherti/kirigami.el")
)

(use-package outline-indent
  :ensure t
  :commands outline-indent-minor-mode
  :hook 
  ((python-mode . outline-indent-minor-mode)
   (python-ts-mode . outline-indent-minor-mode)
   (rust-ts-mode . outline-indent-minor-mode)
   (go-ts-mode . outline-indent-minor-mode)
   (typescript-ts-mode . outline-indent-minor-mode)
   (tsx-ts-mode . outline-indent-minor-mode)
   (js-ts-mode . outline-indent-minor-mode)
   (csharp-ts-mode . outline-indent-minor-mode)
   (java-mode . outline-indent-minor-mode)
   (java-ts-mode . outline-indent-minor-mode)
   (dart-mode . outline-indent-minor-mode)
   (yaml-mode . outline-indent-minor-mode)
   (yaml-ts-mode . outline-indent-minor-mode) 
   (nix-mode . outline-indent-minor-mode)
   (nix-ts-mode . outline-indent-minor-mode)
   (emacs-lisp-mode . outline-indent-minor-mode))
  :custom
  (outline-indent-ellipsis " ..."))

(use-package unity
  :ensure (:host github :repo "elizagamedev/unity.el")
  :commands (unity-mode))

;; (use-package tidal
;;   :ensure t
;;   :config
;;   (setq tidal-boot-script-path
;;         (string-trim
;;          (shell-command-to-string
;;           "ghc-pkg field tidal data-dir --simple-output"))))

(use-package auctex
  :ensure (:host github :repo "emacsmirror/auctex" :branch "master")
  :config
  ;; Basic AUCTeX settings
  (setq TeX-save-query nil)
  (setq TeX-auto-save t)
  (setq TeX-parse-self t)
  (setq TeX-master nil)
  
  ;; PDF viewer configuration
  (setq TeX-view-program-selection '((output-pdf "PDF Tools")))
  ;; (setq TeX-view-program-selection '((output-pdf "Sioyek")))
  ;; (setq TeX-view-program-list '(("PDF Tools" TeX-pdf-tools-sync-view)))
  (setq TeX-source-correlate-start-server t)
  (setq LaTeX-command "latex -shell-escape --synctex=1")
  ;; Auto-refresh PDF buffer after compilation
  (add-hook 'TeX-after-compilation-finished-functions #'TeX-revert-document-buffer)
  ;; Academic writing specific settings
  (setq LaTeX-babel-hyphen nil) ; Prevent issues with academic citations
  (setq LaTeX-electric-left-right-brace t)
  (setq TeX-electric-escape nil)
  
  ;; Preview settings for academic documents
  (setq preview-scale-function 1.2)
  (setq preview-default-option-list '("displaymath" "floats" "graphics" "textmath" "sections" "footnotes"))
  (setq-default TeX-output-dir "build")
  ;; Enable folding for large academic documents
  (add-hook 'LaTeX-mode-hook 'TeX-fold-mode)
  (add-hook 'LaTeX-mode-hook 'LaTeX-math-mode)
  (add-hook 'LaTeX-mode-hook 'turn-on-reftex)
  (add-hook 'LaTeX-mode-hook (lambda ()
                               (evil-define-key '(normal visual) LaTeX-mode-map
                                 "j" "gj"
                                 "k" "gk"
                                 )))
  (add-hook 'LaTeX-mode-hook
            (lambda ()
              (setq TeX-source-correlate-mode t)))

  )

(use-package evil-tex
  :ensure t
  :after tex evil
  :hook (LaTeX-mode . evil-tex-mode)
  )

(use-package pdf-tools
  :ensure t
  :magic ("%PDF" . pdf-view-mode)
  :config
  (pdf-tools-install)
  :init
  (setq-default pdf-view-display-size 'fit-page)
  (setq pdf-annot-activate-created-annotations t)
  (setq pdf-cache-image-limit 15)
  (setq pdf-view-resize-factor 1.1)
  (setq pdf-view-large-file-size (* 50 1024 1024))
  ;; Sync settings
  (setq pdf-sync-forward-display-action
        '(display-buffer-reuse-window (reusable-frames . t)))
  (setq pdf-sync-backward-display-action
        '(display-buffer-reuse-window (reusable-frames . t)))
  
  ;; Enable Evil normal state in pdf-view-mode
  (evil-set-initial-state 'pdf-view-mode 'normal)
  
  ;; Evil keybindings for pdf-view-mode
  (evil-define-key 'normal pdf-view-mode-map
    ;; Navigation
    (kbd "j") 'pdf-view-next-line-or-next-page
    (kbd "k") 'pdf-view-previous-line-or-previous-page
    (kbd "h") 'image-backward-hscroll
    (kbd "l") 'image-forward-hscroll
    (kbd "J") 'pdf-view-next-page
    (kbd "K") 'pdf-view-previous-page
    (kbd "gg") 'pdf-view-first-page
    (kbd "G") 'pdf-view-last-page
    (kbd "gt") 'pdf-view-goto-page
    
    ;; Zoom
    (kbd "+") 'pdf-view-enlarge
    (kbd "=") 'pdf-view-enlarge
    (kbd "-") 'pdf-view-shrink
    
    (kbd "/") 'pdf-occur
    (kbd "n") 'pdf-occur-next-item
    (kbd "N") 'pdf-occur-previous-item   
    ;; Annotations
    (kbd "a h") 'pdf-annot-add-highlight-markup-annotation
    (kbd "a t") 'pdf-annot-add-text-annotation
    (kbd "a d") 'pdf-annot-delete
    
    ;; Other
    (kbd "q") 'quit-window
    (kbd "o") 'pdf-occur
    (kbd "r") 'pdf-view-revert-buffer)
  
  :hook (pdf-view-mode . (lambda ()
                           (display-line-numbers-mode 0))))

(use-package citar
  :ensure t
  :bind (("C-c b" . citar-insert-citation)
         :map minibuffer-local-map
         ("M-b" . citar-insert-preset))
  :custom

  ;; Point to your bibliography files (only when present so new machines don't error)
  (citar-bibliography
   (let ((bib (expand-file-name "~/Notes/Files/Library.bib")))
     (if (file-exists-p bib)
         (list bib)
       (when (file-directory-p (expand-file-name "~/Notes"))
         (display-warning 'init (format "Bibliography file not found: %s" bib) :warning))
       nil)))
  
  ;; PDF and note directories for academic papers
  (citar-library-paths '("~/Notes/Files/"))
  (citar-notes-paths '("~/Notes/ResearchNotes"))
  
  ;; Academic citation formats
  (citar-at-point-function 'embark-act)
  :hook
  (LaTeX-mode . citar-capf-setup)
  (org-mode . citar-capf-setup))

(defun citar-org-noter-open ()
  "Select a reference from Citar, open its PDF, and start an Org-noter session."
  (interactive)
  (require 'citar)
  (require 'org-noter)
  (let* ((key (citar-select-ref))
         (files-hash (citar-get-files key))
         (files (when (hash-table-p files-hash)
                  (flatten-list (hash-table-values files-hash))))
         (file (car files)))
    (if (and file (file-exists-p file))
        (progn
          ;; Open the PDF
          (find-file file)
          ;; Start Org-noter
          (org-noter))
      (message "No PDF found for entry: %s" key))))

(use-package citar-org-roam
  :ensure t
  :after (citar org-roam)
  :config 
  (setq citar-org-roam-capture-template-key "n")
  (setq citar-org-roam-note-title-template "${title}")
  (citar-org-roam-mode))

(use-package citar-embark
  :ensure t
  :after citar embark
  :config (citar-embark-mode))

;; Word count for academic papers
(use-package wc-mode
  :ensure t
  :hook (LaTeX-mode . wc-mode)
  :config
  (setq wc-modeline-format "WC[%tw/%tcw]"))

(use-package langtool
  :ensure t
  :bind ("C-c m" . langtool-check)
  :config
  (setq langtool-language-tool-jar nil)  ; Don't use JAR file
  (setq langtool-java-classpath nil)     ; Use command-line tool instead
  (setq langtool-bin "languagetool-commandline")  ; Use the executable
  (setq langtool-default-language "en-US"))

(use-package git-timemachine
  :ensure (:host codeberg :repo "pidu/git-timemachine")
  :defer t
  )

(use-package git-gutter
  :ensure t
  :hook ((prog-mode text-mode conf-mode) . git-gutter-mode)
  :config
  (setq git-gutter:added-sign "+")
  (setq git-gutter:deleted-sign "-")
  (setq git-gutter:modified-sign "~")
  (set-face-foreground 'git-gutter:added "green")
  (set-face-foreground 'git-gutter:deleted "red")
  (set-face-foreground 'git-gutter:modified "yellow")
  ;; (global-git-gutter-mode +1)
  )

(use-package git-gutter-fringe
  :ensure t
  :after git-gutter
  :config
  (setq-default fringes-outside-margins t)
  (fringe-mode '(15 . 15)))

(use-package rainbow-csv
  :ensure (:host github :repo "emacs-vs/rainbow-csv")
  :hook ((csv-mode . rainbow-csv-mode)
         (tsv-mode . rainbow-csv-mode)))

(use-package gptel
  :ensure (:host github :repo "karthink/gptel" :branch "master" :depth nil)
  :defer t
  :commands (gptel gptel-send gptel-menu gptel-rewrite)
  :config
  (setq gptel-log-level nil
        gptel-include-reasoning t
        gptel-max-tokens nil
        gptel-default-mode 'org-mode
        gptel-agent-skill-dirs '("~/.agents/skills/" "~/.pi/agent/skills/")
        gptel-curl-extra-args
        '("--retry" "5"
          "--retry-delay" "2"
          "--retry-max-time" "60"
          "--retry-all-errors"))

  (defvar-local my/opencode-session-id nil
    "Stable per-buffer session ID sent in `x-opencode-session' for OpenCode Go.")

  (defun my/opencode-generate-uuid ()
    "Generate a random UUIDv4 string without external dependencies."
    (let ((hex (md5 (format "%s-%s-%s-%s"
                            (emacs-pid) (current-time) (random) (buffer-name)))))
      (format "%s-%s-4%s-a%s-%s"
              (substring hex 0 8)
              (substring hex 8 12)
              (substring hex 13 16)
              (substring hex 17 20)
              (substring hex 20 32))))

  (defun my/opencode-api-key ()
    "Resolve OpenCode API key from env, `opencode-api', sops-nix secret, or auth-source."
    (or (let ((env-key (getenv "OPENCODE_API_KEY")))
          (and env-key (not (string-empty-p env-key)) env-key))
        (and (bound-and-true-p opencode-api)
             (stringp opencode-api)
             (not (string-empty-p opencode-api))
             opencode-api)
        (cl-loop for path in (list
                              (expand-file-name
                               "secrets/opencode_go"
                               (or (getenv "XDG_RUNTIME_DIR")
                                   (format "/run/user/%d" (user-uid))))
                              (expand-file-name "~/.config/sops-nix/secrets/opencode_go"))
                 when (file-readable-p path)
                 return (with-temp-buffer
                          (insert-file-contents path)
                          (string-trim (buffer-string))))
        (when (fboundp 'gptel-api-key-from-auth-source)
          (ignore-errors (gptel-api-key-from-auth-source "opencode.ai")))))

  (defun my/opencode-header (info)
    "Build HTTP headers for OpenCode Go, including `x-opencode-session'."
    (let* ((buf (or (plist-get info :buffer) (current-buffer)))
           (session-id (with-current-buffer buf
                         (or my/opencode-session-id
                             (setq my/opencode-session-id
                                   (my/opencode-generate-uuid)))))
           (key (gptel--get-api-key)))
      (append
       (when key `(("Authorization" . ,(concat "Bearer " key))))
       `(("x-opencode-session" . ,session-id)
         ("x-opencode-client" . "gptel")))))

  (defvar azure
    (gptel-make-openai "Azure"
      :host "emacs-resource.services.ai.azure.com"
      :protocol "https"
      :endpoint "/openai/v1/chat/completions"
      :stream t
      :models '((Kimi-K2.6-1) (DeepSeek-V4-Flash))
      :key (lambda () azure-api)))

  (defvar openrouter
    (gptel-make-openai "OpenRouter"
      :host "openrouter.ai"
      :endpoint "/api/v1/chat/completions"
      :stream t
      :models '((google/gemma-4-31b-it:free) (deepseek/deepseek-v4-flash))
      :key (lambda () openrouter-api)))

  (defvar opencode-go
    (gptel-make-openai "OpenCode-Go"
      :host "opencode.ai"
      :protocol "https"
      :endpoint "/inference/go/openai/v1/chat/completions"
      :stream t
      :models '(deepseek-v4.1-flash
                deepseek-v4-pro
                glm-5.3-flash
                glm-5.3
                kimi-k3
                kimi-k3.1-pro
                kimi-k2.7-code
                minimax-m3.1-flash
                mimo-v2.6-pro
                mimo-v2.6-flash
                beam-free)
      :header #'my/opencode-header
      :key #'my/opencode-api-key))

  (setq gptel-backend opencode-go
        gptel-model 'deepseek-v4.1-flash))

(use-package gptel-agent
  :ensure (:host github :repo "karthink/gptel-agent" :branch "master" :depth nil)
  :after gptel
  :config (gptel-agent-update))

;; (use-package ob-gptel
;;   :ensure t
;;   :config
;;   (add-to-list 'org-babel-load-languages '(gptel . t))
;;   (defun ob-gptel-setup-completions ()
;;     (add-hook 'completion-at-point-functions
;;               'ob-gptel-capf nil t))
;;   :hook (org-mode . ob-gptel-setup-completions))

;; (use-package agent-shell
;;     :ensure t
;;     :config
;;     (when-let ((pi-bin (getenv "PI_NPM_BIN")))
;;   (add-to-list 'exec-path pi-bin))
;; )

(use-package mcp
  :ensure t
  :after gptel
  ;; :hook (after-init . mcp-hub-start-all-server)
  :custom
  (mcp-hub-servers
   `(("tavily" . (:command "npx"
                           :args ("-y" "tavily-mcp")
                           :env (:TAVILY_API_KEY ,tavily-api)))
     ("exa" . (:url "https://mcp.exa.ai/mcp?tools=web_search_exa,web_fetch_exa,web_search_advanced_exa"
               :env (:x-api-key ,exa-api)))
     ))
  :config
  (setq jsonrpc-default-request-timeout 200)
  :init
  (require 'gptel-integrations)
  )

;; (use-package agent-shell
;;   :ensure t
;;   :bind (:map agent-shell-mode-map
;;               ("RET" . newline)
;;               ("C-c C-c" . shell-maker-submit)
              ;; ("C-c C-k" . agent-shell-interrupt)))

;; Buffer-local direnv integration for per-project Nix devshells
;; Hooked late on after-init so it runs before LSP/flycheck look up executables
(use-package envrc
  :ensure t
  :init
  (add-hook 'after-init-hook #'envrc-global-mode 90))

(defun my-get-citar-resources (citekey)
  "Get all resources associated with CITEKEY.
returns an alist of (type . resource) pairs."
  (let ((resources '()))
    (dolist (type citar-open-resources)
      (when-let* ((resource (citar--get-resource citekey type)))
        (push (cons type resource) resources)))
    (nreverse resources)))

(defun my-get-citar-pdf-path (citekey)
  "Get the PDF file path for CITEKEY, if it exists."
  (when-let* ((files-hash (citar-get-files (list citekey)))
              (file-list (gethash citekey files-hash))
              (pdf-file (seq-find (lambda (f) 
                                    (string-match-p "\\.pdf\\'" f))
                                  file-list)))
    pdf-file))

;; ;; Alternative: Get all PDF paths
;; (defun my-get-citar-pdf-paths (citekey)
;;   "Get all PDF file paths for CITEKEY."
;;   (when-let ((files-hash (citar-get-files (list citekey)))
;;              (file-list (gethash citekey files-hash)))
;;     (seq-filter (lambda (f) (string-match-p "\\.pdf\\'" f))
;;                 file-list)))

(defun my-export-citar-to-jsonl ()
  "Export all citar entries to JSONL file in ~/Notes.
Each line contains: id, citekey, pdf file path, and OCRconverted flag.
Preserves existing entries to avoid overwriting."
  (interactive)
  (let* ((output-file (expand-file-name "~/Notes/citar-entries.jsonl"))
         (existing-citekeys (make-hash-table :test 'equal))
         (existing-entries '())
         (all-entries (citar-get-entries))
         (entry-id 0))
    
    ;; Read existing entries if file exists
    (when (file-exists-p output-file)
      (with-temp-buffer
        (insert-file-contents output-file)
        (goto-char (point-min))
        (while (not (eobp))
          (let* ((line (buffer-substring-no-properties 
                        (line-beginning-position) 
                        (line-end-position)))
                 (json-object (ignore-errors (json-read-from-string line))))
            (when json-object
              (let ((citekey (cdr (assoc 'citekey json-object))))
                (when citekey
                  (puthash citekey t existing-citekeys)
                  (push json-object existing-entries)
                  (setq entry-id (max entry-id (1+ (cdr (assoc 'id json-object)))))))))
          (forward-line 1))))
    
    ;; Reverse to maintain original order
    (setq existing-entries (nreverse existing-entries))
    
    ;; Process all citekeys
    (with-temp-file output-file
      ;; Write existing entries first
      (dolist (entry existing-entries)
        (insert (json-encode entry))
        (insert "\n"))
      
      ;; Add new entries only
      (maphash (lambda (citekey _entry-data)
                 (unless (gethash citekey existing-citekeys)
                   (when-let* ((pdf-path (my-get-citar-pdf-path citekey)))
                     (message "Path: %s" pdf-path)
                     (let ((entry `((id . ,entry-id)
                                    (citekey . ,citekey)
                                    (pdf_file_path . ,pdf-path)
                                    (OCRconverted . :json-false))))
                       (insert (json-encode entry))
                       (insert "\n")
                       (setq entry-id (1+ entry-id))))))
               all-entries))
    
    (message "Exported %d citar entries to %s" 
             (hash-table-count all-entries) output-file)))

(use-package smudge
  :ensure t
  :defer t
  :config
  (global-smudge-remote-mode)
  :init
  (setq smudge-player-status-truncate-length 50)
  :custom
  (smudge-oauth2-client-secret spotify_client_secret)
  (smudge-oauth2-client-id spotify_client_id)
  (smudge-player-status-format "%t - %a")
  (smudge-status-location 'title-bar)
  (smudge-title-bar-separator " | ")
  ;; optional: enable transient map for frequent commands
  (smudge-player-use-transient-map t)
  )

(defun ghostel-split ()
  "Open ghostel in a vertical split."
  (interactive)
  (split-window-right)
  (other-window 1)
  (ghostel))

(defun ghostel-new-frame ()
  "Open ghostel in a new frame."
  (interactive)
  (select-frame (make-frame))
  (ghostel))

(defun gptel-split ()
  (interactive)
  (split-window-right)
  (other-window 1)
  (switch-to-buffer (gptel (generate-new-buffer-name "*gptel*"))))

(defun open-messages-buffer ()
"Open the *Messages* buffer in a vertical split."
  (interactive)
  (let ((buf (get-buffer "*Messages*")))
    (if buf
        (select-window (split-window-right))
      (setq buf (get-buffer-create "*Messages*")))
    (switch-to-buffer buf)))

(defun open-lazygit ()
  (interactive)
  (let* ((root (or (locate-dominating-file default-directory ".git")
                   default-directory))
         (buf-name (format "*ghostel-lazygit:%s*"
                           (file-name-nondirectory
                            (directory-file-name root))))
         (buf (get-buffer buf-name)))
    (if (and buf (buffer-live-p buf))
        (progn
          (switch-to-buffer buf)
          (evil-emacs-state))
      (let ((default-directory root))
        (ghostel)
        (rename-buffer buf-name)
        (evil-emacs-state)
        (sleep-for 0.3)
        (process-send-string
         (get-buffer-process (current-buffer))
         "lazygit\n")))))

(defun open-lazypi ()
  "Open or switch to LazyPi (pi) inside a dedicated ghostel buffer for the current project."
  (interactive)
  (let* ((root (or (locate-dominating-file default-directory ".git")
                   default-directory))
         (buf-name (format "*ghostel-lazypi:%s*"
                           (file-name-nondirectory
                            (directory-file-name root))))
         (buf (get-buffer buf-name)))
    (if (and buf (buffer-live-p buf))
        (progn
          (switch-to-buffer buf)
          (when (fboundp 'evil-insert-state) (evil-insert-state)))
      (let ((default-directory root))
        (ghostel)
        (rename-buffer buf-name)
        (setq-local evil-ghostel-escape 'terminal)
        (when (fboundp 'evil-insert-state) (evil-insert-state))
        (sleep-for 0.3)
        (process-send-string
         (get-buffer-process (current-buffer))
         "pi\n")))))

(defun shell-command-open-explorer()
  "Run the shell alias `exp` using an interactive shell."
  (interactive)
  (let ((shell-command-switch "-ic"))
    (shell-command "exp")))

(use-package general
  :ensure t
  :after evil
  :config
  (general-evil-setup)
  ;; set up 'SPC' as the global leader key
  (general-create-definer leader-key
    :states '(normal insert visual emacs)
    :keymaps 'override
    :prefix "SPC" ;; set leader
    :global-prefix "M-SPC") ;; access leader in insert mode

  (general-define-key
   :states 'normal
   :keymaps 'override
   "zo" #'kirigami-open-fold
   "zO" #'kirigami-open-fold-rec
   "zc" #'kirigami-close-fold
   "za" #'kirigami-toggle-fold
   "zr" #'kirigami-open-folds
   "zm" #'kirigami-close-folds)

  
  (general-define-key
   :states 'normal
   :keymaps 'override
   "<escape>" (lambda ()
                (interactive)
                (evil-ex-nohighlight)))
  (leader-key
    "SPC" '(consult-find-home :wk "Consult Find")
    "." '(find-file :wk "Find file")
    "f c" '((lambda () (interactive) (find-file "~/.dotfiles/emacs/config.org")) :wk "Edit Emacs Config")
    "f n" '((lambda () (interactive) (find-file "~/.dotfiles/nix-config/nix.org")) :wk "Edit Nix Config")
    "f r" '(consult-recent-file :wk "Find Recent Files")
    "f /" '(consult-line :wk "Find Line")
    "TAB TAB" '(evilnc-comment-or-uncomment-lines :wk "Comment lines"))


  (leader-key
    "a" '(:ignore t :wk "Agenda")
    "a o" '(org-agenda :wk "Open Agenda")
    )

  (leader-key
    "l" '(:ignore t :wk "LSP"))

  (leader-key
    "b" '(:ignore t :wk "buffer/bookmarks")
    "b b" '(consult-buffer :wk "Switch buffer")
    "b i" '(ibuffer :wk "Ibuffer")
    "b k" '(kill-buffer :wk "Kill buffer")
    "b n" '(next-buffer :wk "Next buffer")
    "b p" '(previous-buffer :wk "Previous buffer")
    "b r" '(revert-buffer :wk "Reload buffer")
    "b j" '(bookmark-jump :wk "Jump to Bookmark")
    "b s" '(bookmark-set :wk "Set Bookmark")
    )

  (leader-key
    "k" '(consult-yank-from-kill-ring :wk "Yank from Kill Ring")
    )

  (leader-key
    "e" '(:ignore t :wk "Evaluate")
    "e b" '(eval-buffer :wk "Evaluate the elisp in buffer")
    "e d" '(eval-defun :wk "Evaluate defun containing or after point")
    "e e" '(eval-expression :wk "Evaluate elisp expression")
    "e l" '(eval-last-sexp :wk "Evaluate elisp expressions before point")
    "e r" '(eval-region :wk "Evaluate elisp in region")
    "e s" '(eshell :which-key "Eshell")
    )

  
  (leader-key
    "g" '(:ignore t :wk "GPTEL")
    "g a" '(gptel-add :wk "Add to Context")
    "g q" '(gptel-agent :wk "Start GPTEL Agent")
    "g c" '(gptel-context-remove-all :wk "Clear Context")
    "g f" '(gptel-add-file :wk "Add file to Context")
    "g g" '(gptel-split :wk "Open Gptel")
    "g m" '(gptel-menu :wk "Open Transient Menu")
    "g r" '(gptel-rewrite :wk "Rewrite")
    )

  (leader-key
    "m" '(:ignore t :wk "Org")
    "m e" '(org-export-dispatch :wk "Org export dispatch")
    "m i" '(org-toggle-item :wk "Org toggle item")
    "m t" '(org-todo :wk "Org todo")
    "m B" '(org-babel-tangle :wk "Org babel tangle")
    "m T" '(org-todo-list :wk "Org todo list")
    )

  (leader-key
    :states '(normal)
    "m n" '(org-babel-next-src-block :wk "Next src block")
    "m p" '(org-babel-previous-src-block :wk "Previous src block")
    )

  (leader-key
    "m b" '(:ignore t :wk "Tables")
    "m b -" '(org-table-insert-hline :wk "Insert hline in table"))

  (leader-key
    "m d" '(:ignore t :wk "Date/deadline")
    "m d t" '(org-time-stamp :wk "Org time stamp")
    )

  (leader-key
    :states '(normal visual)
    "o" '(:ignore t :wk "More Org")
    
    "o j" '(consult-org-heading :wk "Org Jump")   
    
    "o t" '(:ignore t :wk "Transclusion")
    "o t t" '(org-transclusion-make-from-link :wk "Transcl. Atomic Note")
    "o t o" '(org-transclusion-open-source :wk "Open Transcl. in Buffer")
    "o t e" '(org-transclusion-live-sync-start :wk "Live Edit Transcl.")
    "o t r" '(org-transclusion-refresh :wk "Refresh Transcl.")

    "o r" '(:ignore t :wk "Org Roam")
    "o r i" '(org-roam-node-insert :wk "Link Node")
    "o r f" '(consult-org-roam-find-by-title :wk "Find Node")
    "o r s" '(org-roam-buffer-toggle-and-focus :wk "Show Backlink")
    "o r t" '(org-roam-tag-node-insert :wk "Roam Tag")
    "o r b" '(consult-org-roam-backlinks :wk "Backlinks")
    "o r r" '(consult-org-roam-backlinks-recursive :wk "Backlinks Recursive")
    "o r l" '(consult-org-roam-forward-links :wk "Forward Links")
    

    "o n n" '(citar-create-note :wk "New Research Note")
    "o n o" '(citar-open-note :wk "Open Note")
    "o n s" '(citar-org-noter-open :wk "Noter Session")
    "o n i" '(org-noter :wk "Noter Session Immediate")
    "o n f" '(citar-org-roam-open-current-refs :wk "Open Paper")
    
    "o s" '(:ignore t :wk "Insert Source Block Templates")
    "o s r" '(tempo-template-jupyter-R :wk "Insert Jupyter R block")
    "o s R" '(tempo-template-rust :wk "Insert Rust block")
    "o s g" '(tempo-template-go :wk "Insert Go block")
    "o s n" '(tempo-template-nix :wk "Insert Nix block")
    "o s j" '(tempo-template-jupyter-python :wk "Insert Jupyter Python block")
    "o s p" '(tempo-template-python :wk "Insert Python block")
    "o s e" '(tempo-template-emacs-lisp :wk "Insert Emacs Lisp block")

    "o o" '(my/olivetti-toggle-manual :wk "Toggle Olivetti")

    "o c" '(:ignore t :wk "Org Capture")
    "o c s" '(org-roam-capture :wk "Org Capture"))  

  (leader-key
    "p" '(projectile-command-map :wk "Projectile"))

  (leader-key
    "h" '(:ignore t :wk "Help")
    "h p" '(describe-package :wk "Describe Package")
    "h f" '(helpful-function :wk "Describe function")
    "h v" '(helpful-variable :wk "Describe Variable")
    "h k" '(helpful-key :wk "Describe Key")
    "h r r" '((lambda() (interactive) (load-file "~/.dotfiles/emacs/init.el") (ignore (elpaca-process-queues))) :wk "Reload emacs config")
    "h r R" '((lambda() (interactive) (restart-emacs)) :wk "Complete restart emacs"))

  (leader-key
    "j" '(:ignore t :wk "Jupyter / Org Babel")
    "j c" '(org-ctrl-c-ctrl-c :wk "Execute Cell")
    "j k" '(hydra-org-babel/navigate/body :which-key "Babel Navigate")
    "j j" '(hydra-org-babel/navigate/body :which-key "Babel Navigate")
    "j h" '(consult-org-heading :wk "Org Headings"))

  (leader-key
    "t" '(:ignore t :wk "Toggle")
    "t e" '(envrc-reload :wk "Reload Envrc Environment")
    "t h" '(open-lazygit :wk "Open Lazygit")
    "t g" '(grease-here :wk "Open Grease here")
    "t l" '(display-line-numbers-mode :wk "Toggle line numbers")
    "t m" '(open-messages-buffer :wk "Toggle Message Buffer")
    "t p" '(open-lazypi :wk "Open LazyPi")
    "t v" '(ghostel-split :wk "Toggle Terminal")
    "t V" '(ghostel-new-frame :wk "Toggle Terminal new frame")
    "t w" '(shell-command-open-explorer :wk "Open Windows Explorer in pwd")
    "t t" '(visual-line-mode :wk "Toggle truncated lines")
    )

  (leader-key
    "w" '(:ignore t :wk "Windows")
    ;; Window splits
    "w c" '(evil-window-delete :wk "Close window")
    "w C" '(delete-other-windows :wk "Close all windows")
    "w n" '(evil-window-new :wk "New window")
    "w s" '(evil-window-split :wk "Horizontal split window")
    "w v" '(evil-window-vsplit :wk "Vertical split window")
    ;; Window motions
    ;; "w h" '(evil-window-left :wk "Window Left")
    ;; "w j" '(evil-window-down :wk "Window Down")
    ;; "w k" '(evil-window-up :wk "Window Up")
    ;; "w l" '(evil-window-right :wk "Window Right")
    "w w" '(ace-window :wk "Switch Window")
    ;; Move Windows
    "w H" '(buf-move-left :wk "Buffer Move Left")
    "w J" '(buf-move-down :wk "Buffer Move Down")
    "w K" '(buf-move-up :wk "Buffer Move Up")
    "w L" '(buf-move-right :wk "Buffer Move Right")
    ;; New Window
    "w N" '(make-frame-command :wk "New Frame")
    )


  (leader-key "," '(ace-window :which-key "Switch Window"))
  (leader-key "<" '(ace-window-with-help :which-key "Switch Window"))
  (leader-key "W" '(hydra-window-resize/body :which-key "resize window"))

  (leader-key
    "s" '(:keymap smudge-command-map :package smudge :wk "Spotify"))

  )



(global-set-key (kbd "C-x h") 'previous-buffer)
(global-set-key (kbd "C-x l") 'next-buffer)



(use-package hydra
  :ensure t
  :after general
  :config
  (defhydra hydra-window-resize (:hint nil :timeout 5)
    "
Resize window   
_=_: grow horiz    _-_: shrink horiz
_[_: grow vert     _]_: shrink vert
_q_: quit

Move window
_h_: move left _j_: move down
_k_: move up _l_:move right
_q_: quit
"

    ("h" evil-window-left)
    ("j" evil-window-down)
    ("k" evil-window-up)
    ("l" evil-window-right)
    ("w" evil-window-next)
    ("=" enlarge-window-horizontally)
    ("-" shrink-window-horizontally)
    ("[" enlarge-window)
    ("]" shrink-window)
    ("q" nil "quit"))

  (defhydra hydra-org-babel/navigate (:hint nil :timeout 5)
    "
Org Babel Naviagtionwindow
_j_: next block    _k_: previous block 
"
    ("j" org-next-block)
    ("k" org-previous-block)
    ("q" nil "quit"))

  )

(use-package hydra-posframe
  :ensure (:host github :repo "Ladicle/hydra-posframe")
  :after general
  :init
  (hydra-posframe-mode)
  )

(use-package transient
  :ensure t
  :defer t
  )

(use-package casual
  :ensure t
  :defer t
  )

;; (use-package deadgrep
;;   :ensure t
;;   :bind (("C-c H" . deadgrep)))

;; (use-package zoxide
;;   :ensure t
;;   :config
;;   :custom
;;   (zoxide-add-to-history t))

;; (use-package vterm
;;   :ensure t
;;   :config
;;   (setq vterm-shell (or (executable-find "zsh") "/bin/zsh"))
;;   (setq vterm-max-scrollback 5000)
;;   (setq vterm-shell-args '("-l"))
;;   (evil-set-initial-state 'vterm-mode 'emacs)
;;   :hook ((vterm-mode . (lambda () (display-line-numbers-mode 0)))))

;; (use-package vterm-toggle
;;   :ensure t
;;   :config
;;   (setq vterm-toggle-fullscreen-p t))

;; (use-package neotree
;;   :ensure t
;;   :config
;;   (setq neo-smart-open t
;; 	neo-show-hidden-files t
;; 	neo-window-width 35
;; 	neo-window-fixed-size nil
;; 	inhibit-compacting-font-caches t
;; 	projectile-switch-project-action 'neotree-projectile-action) 
;;   (setq neo-theme (if (display-graphic-p) 'nerd-icons))
;;   ;; truncate long file names in neotree
;;   (add-hook 'neo-after-create-hook
;;             #'(lambda (_)
;; 		(with-current-buffer (get-buffer neo-buffer-name)
;;                   (setq truncate-lines t)
;;                   (setq word-wrap nil)
;;                   (make-local-variable 'auto-hscroll-mode)
;;                   (setq auto-hscroll-mode nil)))))

(when (and (eq system-type 'gnu/linux)
           (getenv "WSLENV"))
  (let ((cmd-exe "/mnt/c/Windows/System32/cmd.exe")
        (cmd-args '("/c" "start")))
    (when (file-exists-p cmd-exe)
      (setq browse-url-generic-program cmd-exe
            browse-url-generic-args cmd-args
            browse-url-browser-function 'browse-url-generic))))
