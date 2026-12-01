;;; emacs.el --- native Emacs with a few choice packages. -*- lexical-binding: t; -*-

;;;; Identity
(setq user-full-name "Adam Patterson"
      user-mail-address "adam@adamrt.com")

;;;; Packages
(require 'package)
;; Only the two Git utilities below are explicitly pinned to MELPA.
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(setq package-archive-priorities '(("gnu" . 10) ("nongnu" . 10) ("melpa" . 0)))
(require 'use-package)
(setq use-package-always-ensure t)

;;;; Basics
(setq inhibit-startup-screen t
      ring-bell-function #'ignore
      use-short-answers t
      create-lockfiles nil
      make-backup-files nil
      auto-save-default nil
      load-prefer-newer t
      sentence-end-double-space nil
      custom-file (expand-file-name "custom.el" user-emacs-directory))

(setq-default indent-tabs-mode nil
              fill-column 80)

;; Backwards kill word if region not selected
(setq kill-region-dwim 'emacs-word) ;; Emacs 31

;; One binding to rule them all! Steve Yegge
;; (global-set-key (kbd "C-w") #'backward-kill-word)
;; (global-set-key (kbd "C-x C-k") #'kill-region)

;;;; macOS
(when (eq system-type 'darwin)
  ;; Emacs.app's bundled GCC derives a nonexistent macOS version (18) from
  ;; Darwin 27, breaking native compilation.  Give it the real one.
  ;; Remove once a fixed Emacs.app build ships.
  (setenv "MACOSX_DEPLOYMENT_TARGET" "27.0")

  (setq mac-command-modifier 'meta
        ns-command-modifier 'meta
        mac-option-modifier 'super
        ns-option-modifier 'super
        mac-right-option-modifier 'none
        ns-right-option-modifier 'none
        delete-by-moving-to-trash t
        trash-directory "~/.Trash")

  ;; Bring Emacs to the front once startup finishes.
  (add-hook 'window-setup-hook
          (lambda ()
            (when (display-graphic-p)
              (select-frame-set-input-focus (selected-frame))))))

;;;; UI
(setq frame-resize-pixelwise t)        ; no gaps when maximized
(setq frame-inhibit-implied-resize t)
(add-to-list 'default-frame-alist '(fullscreen . maximized))

(menu-bar-mode -1)
(when (display-graphic-p)
  (tool-bar-mode -1)
  (scroll-bar-mode -1)
  ;; Prefer Berkeley Mono, fall back to JetBrains Mono.
  (let ((family
         (cond
          ((find-font (font-spec :family "Berkeley Mono")) "Berkeley Mono")
          ((find-font (font-spec :family "JetBrains Mono")) "JetBrains Mono")
          (t (error "Install Berkeley Mono or JetBrains Mono")))))
    (set-face-attribute 'default nil :family family :height 180)))

(setopt mode-line-collapse-minor-modes t) ; one button instead of every lighter
(column-number-mode 1)
(which-function-mode 1)
(which-key-mode 1)

;;;; Editing behavior
(setq global-auto-revert-non-file-buffers t ; refresh Dired too
      recentf-max-saved-items 200)

(global-auto-revert-mode 1)
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(winner-mode 1)
(repeat-mode 1)
(global-hl-line-mode 1)
(delete-selection-mode 1)
(setq scroll-margin 8)

;;;; Completion
(setq completion-auto-help nil
      tab-always-indent 'complete
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t
      completion-ignore-case t)

(use-package vertico
  :config
  (vertico-mode 1)
  (require 'vertico-repeat)
  (add-hook 'minibuffer-setup-hook #'vertico-repeat-save))

(use-package orderless
  :init
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides
        '((file (styles partial-completion basic)))))

(use-package marginalia
  :config
  (marginalia-mode 1))

;;;; Navigation: project and xref
(require 'project)
(when (executable-find "rg")
  (setq xref-search-program 'ripgrep))
(setq xref-prompt-for-identifier nil
      project-switch-commands #'magit-project-status)

;;;; LSP support
(use-package eglot
  :ensure nil
  :hook ((c-mode . eglot-ensure)
         (c-ts-mode . eglot-ensure)
         (go-ts-mode . eglot-ensure))
  :custom
  (eglot-autoshutdown t)
  (eglot-ignored-server-capabilities '(:inlayHintProvider)))

;;;; Compile
(setq compilation-scroll-output 'first-error
      compilation-ask-about-save nil)

;;;; Tree-sitter
;; Use the tree-sitter mode for any language that has one, and offer to
;; install a missing grammar the first time a file of that type is opened.
(setopt treesit-enabled-modes t
        treesit-auto-install-grammar 'ask)

;; Go has no non-tree-sitter mode built in, so map its files directly.
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))

;;;; C
(setq c-ts-mode-indent-style 'k&r
      c-ts-indent-offset 4)

;;;; Go (gofmt ships with the Go toolchain)
(defun my/gofmt-buffer ()
  "Format the buffer with gofmt, preserving point. Leave it alone on errors."
  (when (executable-find "gofmt")
    (let ((out (generate-new-buffer " *gofmt*")))
      (unwind-protect
          (when (zerop (call-process-region (point-min) (point-max)
                                            "gofmt" nil out nil))
            (replace-buffer-contents out))
        (kill-buffer out)))))

(defun my/go-setup ()
  (setq-local indent-tabs-mode t
              tab-width 4)
  (add-hook 'before-save-hook #'my/gofmt-buffer nil t))
(add-hook 'go-ts-mode-hook #'my/go-setup)

;;;; Diff / VC
(setq ediff-window-setup-function #'ediff-setup-windows-plain
      ediff-split-window-function #'split-window-horizontally)

;; No vc UI or keys (Magit does git). The Git backend stays because
;; project.el uses it to find project roots. Restrict it to Git only.
(setq vc-handled-backends '(Git))

;;;; Unix modes / Dired
(add-hook 'sh-mode-hook (lambda () (setq-local sh-basic-offset 2)))
(add-hook 'makefile-mode-hook (lambda () (setq-local indent-tabs-mode t)))

(setq dired-dwim-target t
      dired-listing-switches "-alh"
      dired-recursive-copies 'always
      dired-recursive-deletes 'top
      dired-kill-when-opening-new-dired-buffer t)

;;;; GPG
;; Signed git commits (from Magit) ask for the GPG passphrase in the
;; minibuffer.  gpg-agent hands the prompt to this Emacs pinentry server,
;; which needs `allow-emacs-pinentry' in ~/.gnupg/gpg-agent.conf.
(use-package pinentry
  :config
  (setq epg-pinentry-mode 'loopback)   ; Emacs's own GPG use prompts here too
  (pinentry-start))

;;;; Terminal (Eat)
;; Input modes (switch inside an Eat buffer):
;;   semi-char  default; most keys go to the shell, C-c/C-x/M-x reach Emacs
;;   C-c M-d    char mode: every key goes to the terminal (vim, htop); M-RET exits
;;   C-c C-e    emacs mode: freeze output to scroll, search, copy; C-c C-j returns
;;   C-c C-l    line mode: edit the command line in Emacs, RET sends it
;; Shell integration (dir tracking, prompt jumps): add to ~/.zshrc
;;   [ -n "$EAT_SHELL_INTEGRATION_DIR" ] && source "$EAT_SHELL_INTEGRATION_DIR/zsh"
(use-package eat
  :config
  (setq eat-kill-buffer-on-exit t         ; close the buffer when the shell exits
        ;; Eat's own TERM type isn't readable by privileged programs like
        ;; macOS's setuid top, so use one every system already knows.
        eat-term-name "xterm-256color"))

;; Terminals open in a normal split along the bottom of the frame.
(add-to-list 'display-buffer-alist
             '((major-mode . eat-mode)
               (display-buffer-reuse-window display-buffer-at-bottom)
               (window-height . 0.35)))

(defun my/eat-close-window (process)
  "Close the window that showed PROCESS's buffer once the shell exits."
  (let ((win (get-buffer-window (process-buffer process))))
    (when win
      (run-with-timer 0.1 nil
                      (lambda ()
                        (when (and (window-live-p win)
                                   (not (one-window-p t)))
                          (delete-window win)))))))
(add-hook 'eat-exit-hook #'my/eat-close-window)

;;;; Consult
(use-package consult
  :init
  (setq xref-show-xrefs-function #'consult-xref
        xref-show-definitions-function #'consult-xref
        completion-in-region-function #'consult-completion-in-region))

;;;; Magit
(use-package magit
  :config
  (setq magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1
        magit-diff-refine-hunk t))     ; word-level highlights in the current hunk

;;;; Git utilities
(use-package git-timemachine
  :pin melpa
  :commands git-timemachine-toggle)

(use-package browse-at-remote
  :pin melpa
  :commands (browse-at-remote browse-at-remote-kill))

;; Prefer broader text expansion to the default dabbrev-expand.
(keymap-global-set "M-/" #'hippie-expand)

;;;; Move lines and regions
(use-package move-text
  :bind (("M-p" . move-text-up)
         ("M-n" . move-text-down)))

;; Expand region
(use-package expand-region
  :bind (("C-=" . er/expand-region)
         ("C--" . er/contract-region)
         ("M-i" . er/mark-inside-pairs)
         ("M-o" . er/mark-outside-pairs)
         ("M-I" . er/mark-inside-quotes)
         ("M-O" . er/mark-outside-quotes)))

;;;; Doom-inspired leader (native Emacs, no Evil or General)
;; Extend the existing C-c prefix instead of replacing its keymap.
(defvar my/leader-map (lookup-key (current-global-map) (kbd "C-c"))
  "Personal command bindings within the standard C-c prefix.")

;; Explicit submaps make the hierarchy easy to extend.
(dolist (group '(("b" . "buffer") ("f" . "file") ("p" . "project")
                 ("s" . "search") ("r" . "replace") ("c" . "code")
                 ("g" . "git") ("g o" . "browse remote")
                 ("w" . "window") ("m" . "marks") ("t" . "toggle")
                 ("o" . "open") ("e" . "edit") ("q" . "quit")))
  (define-key my/leader-map (kbd (car group)) (make-sparse-keymap))
  (which-key-add-key-based-replacements
    (concat "C-c " (car group)) (cdr group)))

(defun my/leader-bind (&rest pairs)
  "Bind alternating KEY and COMMAND arguments under C-c."
  (while pairs
    (define-key my/leader-map (kbd (pop pairs)) (pop pairs))))

(my/leader-bind
 ;; Fast access: intentional shortcuts for the most frequent commands.
 "SPC" #'project-find-file
 "."   #'find-file
 ","   #'consult-buffer
 "/"   #'consult-ripgrep
 "'"   #'vertico-repeat
 ":"   #'execute-extended-command
 "u"   #'universal-argument
 "h"   help-map

 ;; Buffers
 "b b" #'consult-buffer
 "b B" #'consult-buffer-other-window
 "b i" #'ibuffer
 "b n" #'next-buffer
 "b p" #'previous-buffer
 "b l" (lambda ()
          "Switch to the most recently used other buffer."
          (interactive)
          (switch-to-buffer (other-buffer (current-buffer) t)))
 "b d" #'kill-current-buffer
 "b s" #'save-some-buffers

 ;; Files
 "f f" #'find-file
 "f r" #'consult-recent-file
 "f s" #'save-buffer
 "f S" #'write-file
 "f R" #'rename-visited-file
 "f c" (lambda ()
          "Open the init file."
          (interactive)
          (find-file user-init-file))
 "f y" (lambda ()
          "Copy the visited file's absolute path."
          (interactive)
          (kill-new (or buffer-file-name (user-error "Not visiting a file"))))

 ;; Projects
 "p p" #'project-switch-project
 "p s" (lambda ()
          "Save all modified project buffers."
          (interactive)
          (project-save-some-buffers t))
 "p b" #'consult-project-buffer
 "p d" #'project-dired
 "p c" #'project-compile
 "p a" #'project-remember-projects-under
 "p k" #'project-kill-buffers
 "p x" #'project-forget-project

 ;; Search and navigation
 "s s" #'consult-line
 "s S" #'consult-line-multi
 "s o" #'occur
 "s i" #'consult-imenu
 "s I" #'consult-imenu-multi
 "s p" #'consult-ripgrep
 "s m" #'consult-mark
 "s M" #'consult-global-mark
 "s k" #'consult-keep-lines
 "s f" #'consult-focus-lines

 ;; Code
 "c A" #'eglot-code-actions
 "c C" #'recompile
 "c D" #'xref-find-references
 "c E" #'consult-flymake
 "c F" #'eglot-format-buffer
 "c a" #'xref-find-apropos
 "c b" #'xref-go-back
 "c c" #'project-compile
 "c d" #'xref-find-definitions
 "c e" #'consult-compile-error
 "c f" #'xref-go-forward
 "c h" #'hs-toggle-hiding
 "c k" #'eldoc-doc-buffer
 "c n" #'next-error
 "c o" #'ff-find-other-file
 "c p" #'previous-error
 "c r" #'eglot-rename
 "c x" #'kill-compilation

 ;; Git
 "g g" #'magit-status
 "g b" #'magit-blame-addition
 "g t" #'git-timemachine-toggle
 "g o" #'browse-at-remote

 ;; Windows (no arrow keys required)
 "w h" #'windmove-left
 "w j" #'windmove-down
 "w k" #'windmove-up                    ;
 "w l" #'windmove-right
 "w =" #'balance-windows
 "w u" #'winner-undo
 "w r" #'winner-redo
 "w d" #'delete-window
 "w o" #'delete-other-windows

 ;; Open modes
 "o t" (lambda ()
          "Open the project terminal or hide its window."
          (interactive)
          (if (and (derived-mode-p 'eat-mode) (not (one-window-p)))
              (delete-window)
            (if (derived-mode-p 'eat-mode)
                (bury-buffer)
              (eat-project))))
 "o T" #'eat
 "o i" #'ielm
 "o a" #'org-agenda
 "o y" #'consult-yank-pop
 "o s" #'whitespace-mode)

;;;; Custom file (keeps Customize output out of this file)
(load custom-file 'noerror 'nomessage)

;;;; Theme: adamrt, a quiet charcoal theme defined inline (no package needed).
(deftheme adamrt "A quiet, nearly monochrome charcoal theme."
  :background-mode 'dark :kind 'color-scheme)

(let* ((bg         "#282c34")
       (bg-alt     "#202325")
       (fg         "#d8dcd9")
       (fg-dim     "#959c98")   ; secondary text
       (fg-soft    "#b0b6b2")   ; types, preprocessor lines
       (comment    "#8a948f")
       (line-bg    "#2b3032")
       (selection  "#303537")
       (border     "#454c4f")
       (region     "#3b464c")
       (search     "#46555e")
       ;; Accent colors.
       (blue       "#8fb8d1")   ; keywords
       (green      "#9fbd8a")   ; strings
       (sand       "#c9b891")   ; function names where declared/defined
       ;; Status colors.
       (red        "#b58f8c")
       (yellow     "#b4aa91")
       ;; Diff backgrounds, pre-blended over bg.
       (added-bg   "#39473f") (added-hl   "#405243") (added-refine   "#495f49")
       (removed-bg "#483a3f") (removed-hl "#554043") (removed-refine "#654749")
       (section-bg "#303741") (heading-bg "#38424d") (heading-hl     "#414e5a"))
  (custom-theme-set-faces
   'adamrt
   ;; Base
   `(default ((t (:background ,bg :foreground ,fg))))
   `(cursor ((t (:background ,fg))))
   `(fringe ((t (:background ,bg))))
   `(region ((t (:background ,region :extend t))))
   `(secondary-selection ((t (:background ,selection))))
   `(highlight ((t (:background ,selection :foreground ,fg))))
   `(hl-line ((t (:background ,line-bg :extend t))))
   `(shadow ((t (:foreground ,fg-dim))))
   `(vertical-border ((t (:foreground ,border))))
   `(window-divider ((t (:foreground ,border))))
   `(minibuffer-prompt ((t (:foreground ,blue))))
   `(link ((t (:foreground ,blue :underline t))))
   `(line-number ((t (:foreground ,border))))
   `(line-number-current-line ((t (:foreground ,fg-dim :background ,line-bg))))
   `(error ((t (:foreground ,red))))
   `(warning ((t (:foreground ,yellow))))
   `(success ((t (:foreground ,green))))
   `(trailing-whitespace ((t (:background ,removed-bg))))
   ;; Search and parens
   `(isearch ((t (:background ,search :foreground ,fg :weight bold))))
   `(lazy-highlight ((t (:background ,selection :foreground ,fg))))
   `(match ((t (:background ,selection :foreground ,blue :weight bold))))
   `(show-paren-match ((t (:background ,selection :weight bold))))
   `(show-paren-mismatch ((t (:background ,removed-hl :foreground ,red))))
   ;; Syntax
   `(font-lock-comment-delimiter-face ((t (:foreground ,comment))))
   `(font-lock-comment-face ((t (:foreground ,comment))))
   `(font-lock-doc-face ((t (:foreground ,comment))))
   `(font-lock-function-name-face ((t (:foreground ,sand))))
   `(font-lock-keyword-face ((t (:foreground ,blue))))
   `(font-lock-preprocessor-face ((t (:foreground ,fg-soft))))
   `(font-lock-string-face ((t (:foreground ,green))))
   `(font-lock-type-face ((t (:foreground ,fg-soft))))
   `(font-lock-warning-face ((t (:foreground ,yellow))))
   ;; Everything else is plain text
   `(font-lock-function-call-face ((t (:foreground ,fg))))
   `(font-lock-variable-name-face ((t (:foreground ,fg))))
   `(font-lock-variable-use-face ((t (:foreground ,fg))))
   `(font-lock-builtin-face ((t (:foreground ,fg))))
   `(font-lock-constant-face ((t (:foreground ,fg))))
   `(font-lock-number-face ((t (:foreground ,fg))))
   `(font-lock-escape-face ((t (:foreground ,fg))))
   `(font-lock-property-name-face ((t (:foreground ,fg))))
   `(font-lock-property-use-face ((t (:foreground ,fg))))
   `(font-lock-operator-face ((t (:foreground ,fg))))
   `(font-lock-negation-char-face ((t (:foreground ,fg))))
   ;; Mode line
   `(mode-line ((t (:background ,selection :foreground ,fg :box nil))))
   `(mode-line-inactive ((t (:background ,bg-alt :foreground ,fg-dim :box nil))))
   `(mode-line-highlight ((t (:background ,border))))
   `(header-line ((t (:background ,bg-alt :foreground ,fg))))
   `(which-func ((t (:foreground ,blue))))
   ;; Completion and which-key
   `(icomplete-selected-match ((t (:background ,selection :foreground ,fg :weight bold))))
   `(completions-common-part ((t (:foreground ,blue))))
   `(completions-first-difference ((t (:foreground ,fg :weight bold))))
   `(completions-highlight ((t (:background ,selection))))
   `(completion-preview ((t (:foreground ,comment))))
   `(which-key-key-face ((t (:foreground ,blue))))
   `(which-key-group-description-face ((t (:foreground ,fg-soft))))
   `(which-key-command-description-face ((t (:foreground ,fg))))
   ;; Diagnostics
   `(flymake-error ((t (:underline (:style wave :color ,red)))))
   `(flymake-warning ((t (:underline (:style wave :color ,yellow)))))
   `(flymake-note ((t (:underline (:style wave :color ,fg-dim)))))
   ;; Dired and xref
   `(dired-directory ((t (:foreground ,blue))))
   `(dired-symlink ((t (:foreground ,fg-soft))))
   `(dired-marked ((t (:foreground ,yellow :background ,selection))))
   `(xref-file-header ((t (:foreground ,fg-soft :weight bold))))
   `(xref-line-number ((t (:foreground ,fg-dim))))
   ;; Diffs and Magit
   `(diff-added ((t (:foreground ,green :background ,added-bg :extend t))))
   `(diff-removed ((t (:foreground ,red :background ,removed-bg :extend t))))
   `(diff-refine-added ((t (:foreground ,fg :background ,added-hl))))
   `(diff-refine-removed ((t (:foreground ,fg :background ,removed-hl))))
   `(diff-refine-changed ((t (:foreground ,fg :background ,selection))))
   `(magit-diff-added ((t (:inherit diff-added))))
   `(magit-diff-removed ((t (:inherit diff-removed))))
   `(magit-diff-added-highlight ((t (:foreground ,green :background ,added-hl :extend t))))
   `(magit-diff-removed-highlight ((t (:foreground ,red :background ,removed-hl :extend t))))
   `(magit-diff-context ((t (:foreground ,fg-soft :background ,bg :extend t))))
   `(magit-diff-context-highlight ((t (:foreground ,fg :background ,section-bg :extend t))))
   `(magit-diff-hunk-heading ((t (:foreground ,fg-soft :background ,heading-bg :extend t))))
   `(magit-diff-hunk-heading-highlight ((t (:foreground ,fg :background ,heading-hl :weight bold :extend t))))
   `(magit-diff-file-heading-highlight ((t (:background ,heading-bg :weight bold :extend t))))
   `(magit-diff-refine-added ((t (:foreground ,fg :background ,added-refine :weight bold))))
   `(magit-diff-refine-removed ((t (:foreground ,fg :background ,removed-refine :weight bold))))
   `(magit-section-highlight ((t (:background ,section-bg :extend t))))
   `(magit-section-heading ((t (:foreground ,blue :weight bold))))
   `(magit-branch-current ((t (:foreground ,blue :weight bold))))
   `(magit-branch-local ((t (:foreground ,fg-soft))))
   `(magit-branch-remote ((t (:foreground ,fg-soft))))
   `(magit-hash ((t (:foreground ,fg-dim))))
   `(magit-filename ((t (:foreground ,fg))))
   `(magit-log-author ((t (:foreground ,fg-soft))))
   `(magit-log-date ((t (:foreground ,fg-dim))))))

(enable-theme 'adamrt)

;;; init.el ends here
