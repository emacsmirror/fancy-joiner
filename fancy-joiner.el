;;; fancy-joiner.el --- Join/split lines like a pro in Bash, Org, and more -*- lexical-binding: t -*-

;; SPDX-FileCopyrightText: © flandrew <https://flandrew.srht.site/listful>

;;---------------------------------------------------------------------------
;; Author:    flandrew
;; Created:   2021-06-14
;; Updated:   2025-03-07
;; Homepage:  <https://flandrew.srht.site/listful/software.html>
;; Keywords:  convenience, tools, editing, outlines
;;---------------------------------------------------------------------------
;; Package-Version:  1.0.1.1-git
;; Package-Requires: ((emacs "25.1"))
;;---------------------------------------------------------------------------

;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published
;; by the Free Software Foundation, either version 3 of the License,
;; or (at your option) any later version.
;;
;; This file is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this file. If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:
;;
;; Fancy Joiner helps you join (and split) lines of text or code in
;; intelligent ways. It's particularly well-suited for use in shell-script
;; and org modes.
;;
;;;; For all the details, please do see the README
;;
;; Open it easily with:
;;   (find-file-read-only "README.org")   <--- C-x C-e here¹
;;
;; or from any buffer:
;;   M-x fancy-joiner-see-readme
;;
;; or read it online:
;;   <https://flandrew.srht.site/listful/sw-emacs-fancy-joiner.html>
;;
;; ¹ or the key that ‘eval-last-sexp’ is bound to, if not C-x C-e.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;; Acknowledgments:
;;
;; Function ‘fancy-joiner-zap-up-to-space’ was adapted from misc.el's
;; ‘zap-up-to-char’.
;;
;; About misc.el:
;;   SPDX-FileCopyrightText:  © Free Software Foundation, Inc.
;;   SPDX-License-Identifier: GPL-3.0-or-later
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;



;;; Code:
;;;; Libraries

(require 'lisp-mnt)  ; ‘lm-summary’, ‘lm-homepage’, ‘lm-version’, ‘lm-header’


;;;; Obsolete symbols

(let ((new 'fancy-joiner)
      (old 'fj)
      (ver "1.0.0"))

  (mapc (lambda (sym) (define-obsolete-variable-alias
                        (intern (format "%s-%s" old sym))
                        (intern (format "%s-%s" new sym)) ver))
        '(leave-pipes-at-eol
          aggressive-indent-when-split-backward-in-sh-mode
          aggressive-indent-when-split-forward-in-sh-mode))

  (mapc (lambda (sym) (define-obsolete-function-alias
                        (intern (format "%s-%s" old sym))
                        (intern (format "%s-%s" new sym)) ver))
        '(zap-up-to-space
          join-forward    join-backward    join
          split-forward   split-backward   split
          absorb-forward  absorb-backward)))


;;;; Package metadata

(defvar fancy-joiner--name "Fancy Joiner")

(defvar fancy-joiner--dot-el
  (format "%s.el" (file-name-sans-extension (eval-and-compile
                                              (or load-file-name
                                                  buffer-file-name)))))
(defvar fancy-joiner--readme-org
  (expand-file-name "README.org" (file-name-directory fancy-joiner--dot-el)))

(defvar fancy-joiner--summary  (lm-summary   fancy-joiner--dot-el))
(defvar fancy-joiner--homepage (lm-homepage  fancy-joiner--dot-el))
(defvar fancy-joiner--version  (lm-with-file fancy-joiner--dot-el
                                 (or (lm-header "package-version")
                                     (lm-version))))


;;;; Customizable variables

(defgroup fancy-joiner nil
  (format "%s." fancy-joiner--summary)
  :group 'convenience
  :link  '(emacs-library-link :tag "Lisp file" "fancy-joiner.el")
  :link  `(file-link :tag "README.org" ,fancy-joiner--readme-org)
  :link  `(url-link  :tag "Homepage"   ,fancy-joiner--homepage))

(defcustom fancy-joiner-leave-pipes-at-eol t
  "In ‘sh-mode’, whether to leave pipes at end of line after splitting.

Suppose you have this piece of code:
        echo things | tr -d s | sed s/$/y/

If non-nil, after fancy-joiner-splitting your code looks like this:
        echo things |
            tr -d s |
            sed s/$/y/

If nil, after fancy-joiner-splitting your code looks like this:
        echo things \\
            | tr -d s \\
            | sed s/$/y/

Although the latter seems to be more popular, the author prefers
the former, and believes that the latter’s popularity is mostly due
to people not knowing that pipes can be left alone just fine at the
end of the line."
  :package-version '(fancy-joiner "1.0.0")
  :group 'fancy-joiner
  :type  'boolean)

(defcustom fancy-joiner-aggressive-indent-when-split-backward-in-sh-mode nil
  "If ‘aggressive-indent-mode’ is installed, when non-nil, force indent.

So try to indent at every press of ‘fancy-joiner-split-backward’.
This means greater chance to see it indented when you hold the key
down to split many lines, but it may come at the cost of a delayed
response.

Note that ‘aggressive-indent-mode’ would respond fine after each
operation if they are discrete and have a bit of time between them,
so this option is probably only useful if you often hold down the
key to split larger chunks of texts and prefer to make sure it gets
indented, in spite of a greater lag."
  :package-version '(fancy-joiner "1.0.0")
  :group 'fancy-joiner
  :type  'boolean)

(defcustom fancy-joiner-aggressive-indent-when-split-forward-in-sh-mode nil
  "If ‘aggressive-indent-mode’ is installed, when non-nil, force indent.

So try to indent at every press of ‘fancy-joiner-split-forward’.
This means greater chance to see it indented when you hold the key
down to split many lines, but it may come at the cost of a delayed
response.

Note that ‘aggressive-indent-mode’ would respond fine after each
operation if they are discrete and have a bit of time between them,
so this option is probably only useful if you often hold down the
key to split larger chunks of texts and prefer to make sure it gets
indented, in spite of a greater lag."
  :package-version '(fancy-joiner "1.0.0")
  :group 'fancy-joiner
  :type  'boolean)


;;;; Commands
;;;;; Minor modes

;; Note: I had a problem with one or another shifted key being automatically
;; “translated” into its non-shifted version, thereby not triggering the right
;; command. I’m not sure of what exactly influences this, but there seems to
;; be some such translated issue when using keyboard notation (such as M-J, or
;; even M-S-j. Using vector notation solved it for me.

;;;;;; non-sh

(defvar fancy-joiner-non-sh-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map [(meta    shift ?j)] 'fancy-joiner-join-backward)
    (define-key map [(meta          ?j)] 'fancy-joiner-join-forward)
    (define-key map [(super   shift ?j)] 'fancy-joiner-absorb-backward)
    (define-key map [(super         ?j)] 'fancy-joiner-absorb-forward)
    map))

(defcustom fancy-joiner-non-sh-mode-lighter " fj"
  "Mode line lighter for ‘fancy-joiner-non-sh-mode’.
Either a string to display in the mode line when
‘fancy-joiner-non-sh-mode’ is on, or nil to display nothing."
  :package-version '(fancy-joiner "1.0.0")
  :group 'fancy-joiner
  :type '(choice (string :tag "Lighter" :value " fj")
                 (const  :tag "Nothing" nil)))

;;;###autoload
(define-minor-mode fancy-joiner-non-sh-mode
  "Enable keys for ‘fancy-joiner’ outside ‘sh-mode’.
Besides ‘sh-mode’, ‘dired-mode’ and ‘special-mode’ are also excluded.

See also ‘fancy-joiner-non-sh-mode-lighter’ and
 ‘global-fancy-joiner-non-sh-mode’."
  :init-value nil
  :lighter fancy-joiner-non-sh-mode-lighter
  :keymap  fancy-joiner-non-sh-mode-map
  :group  'fancy-joiner)

(defun fancy-joiner--turn-on-non-sh-mode ()
  "Enable ‘fancy-joiner-non-sh-mode’ globally."
  (or (derived-mode-p #'sh-mode)
      (derived-mode-p #'dired-mode)
      (derived-mode-p #'special-mode)
      (fancy-joiner-non-sh-mode)))

;;;###autoload
(define-globalized-minor-mode global-fancy-joiner-non-sh-mode
  fancy-joiner-non-sh-mode  fancy-joiner--turn-on-non-sh-mode
  :group 'fancy-joiner)


;;;;;; sh

(defvar fancy-joiner-sh-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map [(meta    shift ?j)] 'fancy-joiner-join-backward)
    (define-key map [(meta          ?j)] 'fancy-joiner-join-forward)
    (define-key map [(super   shift ?j)] 'fancy-joiner-absorb-backward)
    (define-key map [(super         ?j)] 'fancy-joiner-absorb-forward)
    (define-key map [(control shift ?j)] 'fancy-joiner-split-backward)
    (define-key map [(control       ?j)] 'fancy-joiner-split-forward)
    map))

(defcustom fancy-joiner-sh-mode-lighter " fj"
  "Mode line lighter for ‘fancy-joiner-sh-mode’.
Either a string to display in the mode line when
‘fancy-joiner-sh-mode’ is on, or nil to display nothing."
  :package-version '(fancy-joiner "1.0.0")
  :group 'fancy-joiner
  :type '(choice (string :tag "Lighter" :value " fj")
                 (const  :tag "Nothing" nil)))

;;;###autoload
(define-minor-mode fancy-joiner-sh-mode
  "Enable keys for ‘fancy-joiner’ outside ‘sh-mode’.
See also ‘fancy-joiner-sh-mode-lighter’ and
 ‘global-fancy-joiner-sh-mode’."
  :init-value nil
  :lighter fancy-joiner-sh-mode-lighter
  :keymap  fancy-joiner-sh-mode-map
  :group  'fancy-joiner)

(defun fancy-joiner--turn-on-sh-mode ()
  "Enable ‘fancy-joiner-sh-mode’ globally."
  (when (derived-mode-p #'sh-mode)
    (fancy-joiner-sh-mode)))

;;;###autoload
(define-globalized-minor-mode global-fancy-joiner-sh-mode
  fancy-joiner-sh-mode  fancy-joiner--turn-on-sh-mode
  :group 'fancy-joiner)


;;;;; Joining, absorbing, and splitting

;;;;;; Main

;;;###autoload
(defun fancy-joiner-join-forward ()
  "Join current line with next line, removing spaces.
When not in ‘shell-script-mode’, this is essentially the same
as (join-line t). When in ‘shell-script-mode’ but outside comments,
it automagically manages the insertion of [;|&] and other such
end-of-command markers; inside comments, it works like an improved
‘fancy-joiner-absorb-forward’."
  (interactive)
  (fancy-joiner-join 'forward))

;;;###autoload
(defun fancy-joiner-join-backward ()
  "Join current line with previous line, removing spaces.
When not in ‘shell-script-mode’, this is essentially the same
as (join-line nil). When in ‘shell-script-mode’ but outside
comments, it automagically manages the insertion of [;|&] and other
such end-of-command markers; inside comments, it works like an
improved ‘fancy-joiner-absorb-backward’."
  (interactive)
  (fancy-joiner-join))

;;;###autoload
(defun fancy-joiner-absorb-forward ()
  "Join current line with next line, removing various characters.
It removes dashes, asterisks, pluses, and other markers present at
the beginning of the next line if they were followed by at least a
space. Handy to quickly merge sequential org headings, items in org
lists, comment characters ([;#]), etc.

In ‘shell-script-mode’, it only makes sense to use it in commented
lines. But since ‘fancy-joiner-join-forward’ does the same job in
this case, you don’t really need it, so you can do all joinings
with the same key."
  (interactive)
  (fancy-joiner-join-forward)
  ;; No zapping in sh-mode, because the fancy-joiner-join above is already
  ;; detecting commented lines (see cm•cm), and zapping would end up killing
  ;; an extra word — so we correct that. There doesn’t seem to be any other
  ;; case for zapping/absorbing in sh-mode other than commented lines.
  (pcase major-mode
    ('sh-mode (ignore))
    (_        (fancy-joiner-zap-up-to-space))))

;;;###autoload
(defun fancy-joiner-absorb-backward ()
  "Join current line with previous line, removing various characters.
It removes dashes, asterisks, pluses, and other markers present at
the beginning of the next line if they were followed by at least a
space. Handy to quickly merge sequential org headings, items in org
lists, comment characters ([;#]), etc.

In ‘shell-script-mode’, it only makes sense to use it in commented
lines. But since ‘fancy-joiner-join-backward’ does the same job in
this case, you don’t really need it, so you can do all joinings
with the same key."
  (interactive)
  (fancy-joiner-join-backward)
  ;; No zapping in sh-mode, because the fancy-joiner-join above is already
  ;; detecting commented lines (see cm•cm), and zapping would end up killing
  ;; an extra word — so we correct that. There doesn’t seem to be any other
  ;; case for zapping/absorbing in sh-mode other than commented lines.
  (pcase major-mode
    ('sh-mode (ignore))
    (_        (fancy-joiner-zap-up-to-space))))

;;;###autoload
(defun fancy-joiner-split-forward ()
  "Split in two a line containing multiple commands in ‘sh-mode’.
It tries to be roughly the opposite of what the result of
‘fancy-joiner-join-forward’ is. To use it, point must be at the
left of a splitting combination of characters such as [&|;] or the
first part of a case-esac statement."
  (interactive)
  (fancy-joiner-split 'forward))

;;;###autoload
(defun fancy-joiner-split-backward ()
  "Split in two a line containing multiple commands in ‘sh-mode’.
It tries to be roughly the opposite of what the result of
‘fancy-joiner-join-backward’ is. To use it, point must be at the
right of a splitting combination of characters such as [&|;] or the
first part of a case-esac statement."
  (interactive)
  (fancy-joiner-split))

;;;;;; Meta

(defun fancy-joiner-join (&optional bool)
  "Join lines autodetecting context. In ‘sh-mode’, deal with semicolons.

If BOOL is non-nil, do it forward.
If BOOL is     nil, do it backward.

Note that there’s no attempt to fix indentation.
So it works best when using some nice indentation package such as
‘aggressive-indent-mode’."
  (interactive)
  (pcase major-mode
    ('sh-mode
     (join-line bool)
     (when (looking-back "[^;];" (line-beginning-position))
       (delete-char -1))
     (let* ((bol•   (looking-back (rx  bol (0+ blank))
                                  (line-beginning-position)))
            (•eol   (looking-at   (rx (0+ blank) eol)))
            (cm•cm  (and (looking-at   " *#")
                         (looking-back "#.*" (line-beginning-position))))
            (•}     (and (looking-at "}")
                         (not (looking-back
                               (rx (or bol (in ";&|")) (0+ blank))
                               (line-beginning-position)))))
            ({•     (looking-back "[{]"    (line-beginning-position)))
            (•cp    (looking-at   (rx (0+ blank) ")")))
            (op•    (looking-back "[(]"    (line-beginning-position)))
            (opcp•  (looking-back "[(][)]" (line-beginning-position)))
            (bs•    (looking-back "[\\]"   (line-beginning-position)))
            (|&•    (looking-back "[|&]"   (line-beginning-position)))
            (sc×2•  (looking-back ";;"     (line-beginning-position)))
            (•sc×2  (looking-at " *;;"))
            (•|&    (looking-at " *[|&]"))
            (word  '("do" "elif" "else" "if" "in" "then"))
            (wd•    (looking-back (regexp-opt word 'words)
                                  (line-beginning-position))))

       (cond (bs•    (delete-char 1) (delete-char -1))
             ((or  bol• •eol •cp op• |&• sc×2• •sc×2 •|& opcp• wd•) (ignore))
             ;; We act like a smarter fancy-joiner-absorb if a comment is
             ;; found, since we try to detect if we are already inside a
             ;; comment.
             (cm•cm  (fancy-joiner-zap-up-to-space))
             ;; (•cp    (delete-char 1)) ; why did I add that?
             (•}     (insert " ;"))
             ({•     (insert " "))
             (t      (insert ";")))))
    (_ (join-line bool))))

(defun fancy-joiner-split (&optional bool)
  "Split lines autodetecting context. In ‘sh-mode’, deal with semicolons.

If BOOL is non-nil, do it forward.
If BOOL is     nil, do it backward.

Note that there’s no attempt to fix indentation.
So it works best when using some nice indentation package such as
‘aggressive-indent-mode’."
  (interactive)
  (pcase major-mode
    ('sh-mode
     (let* ((tr  '(";;&"))
            (db  '(";;"  ";&"  "&&"  "&|"  "|&"   "||"))
            (sg  '(";"         "&"         "|"        ))
            ({sp (rx "{" blank))
            (cs  (rx bow "case" (1+ blank) (1+ (not (in ";&|")))
                     (1+ blank) "in" blank))
            (re  (concat (regexp-opt sg) "\\|" {sp "\\|" cs)))
       ;; Not used, but left here as reference.
       (ignore tr db)
       ;; Unifying backward and forward didn’t work so well. So I separate
       ;; them, in spite of some repetition.
       (pcase bool
         ;; Splitting backward
         ('nil
          (when (re-search-backward re (line-beginning-position) t 1)
            (let ((sc×2•&     (looking-back ";;"    (line-beginning-position)))
                  (sc&|•sc&|  (looking-back "[;&|]" (line-beginning-position)))
                  (•|         (looking-at   "|"))
                  (•{&        (looking-at   "[{&]"))
                  (•sc        (looking-at   ";"))
                  (•case      (looking-at   "case")))
              (cond (sc×2•&    (fancy-joiner--fob 1 1 3))
                    (sc&|•sc&| (if (not (looking-at "[&|][[:blank:]]*{"))
                                   (fancy-joiner--fob 1 1 2)
                                 (backward-char 1)
                                 (fancy-joiner-split)))
                    (•|        (if (looking-at (rx "|" (0+ blank) "{"))
                                   (fancy-joiner-split)
                                 (if fancy-joiner-leave-pipes-at-eol
                                     (fancy-joiner--fob 1 1 1)
                                   (open-line 1)
                                   (insert "\\"))))
                    (•{&       (fancy-joiner--fob 1 1 1))
                    (•sc       (delete-char 1)
                               (open-line 1))
                    (•case     (re-search-forward (rx blank "in" blank)
                                                  (line-end-position) t 1)
                      (fancy-joiner--fob 0 1 3))))
            (delete-trailing-whitespace (line-beginning-position)
                                        (line-end-position))
            (and fancy-joiner-aggressive-indent-when-split-backward-in-sh-mode
                 (fboundp 'aggressive-indent-indent-defun)
                 (aggressive-indent-indent-defun))))

         ;; Splitting forward
         (_
          (when (re-search-forward re (line-end-position) t 1)
            (let ((sc•sc&     (looking-at   ";&"))
                  (sc&|•sc&|  (looking-at   "[;&|]"))
                  (|•         (looking-back "|"    (line-beginning-position)))
                  (sc•        (looking-back ";"    (line-beginning-position)))
                  (amp•       (looking-back "&"    (line-beginning-position)))
                  ({insp•     (looking-back (rx (or "{" "in") blank)
                                            (line-beginning-position))))
              (cond (sc•sc&    (fancy-joiner--fob 2 1 0 'fl))
                    (sc&|•sc&| (if (not (looking-at "[&|][[:blank:]]*{"))
                                   (fancy-joiner--fob 1 1 0 'fl)
                                 (forward-char 1)
                                 (fancy-joiner-split 'forward)))
                    (|•        (if (or (looking-at   (rx (0+ blank) "{"))
                                       (looking-back (rx bol (0+ blank) "|")
                                                     (line-beginning-position)))
                                   (fancy-joiner-split 'forward)
                                 (unless fancy-joiner-leave-pipes-at-eol
                                   (backward-char 1)
                                   (insert "\\"))
                                 (fancy-joiner--fob 0 1 0 'fl)))
                    (sc•       (delete-char -1)
                               (fancy-joiner--fob 0 1 0 'fl))
                    (amp•      (fancy-joiner--fob 0 1 0 'fl))
                    ({insp•    (fancy-joiner--fob 0 1 0 'fl))))
            (and fancy-joiner-aggressive-indent-when-split-forward-in-sh-mode
                 (fboundp 'aggressive-indent-indent-defun)
                 (aggressive-indent-indent-defun)))))))
    ;; Other modes
    (_ (ignore))))

;;;;;; Other

(defun fancy-joiner-zap-up-to-space ()
  "Delete everything up to the next space, not included."
  (interactive)
  (kill-region (point) (progn
                         (forward-char 1)
                         (unwind-protect
                             (search-forward " " nil nil 1)
                           (backward-char 1))
                         (point))))

;;;;;; Helper

(defun fancy-joiner--fob (&optional f o b fl)
  "Forward F characters, open O lines, backward B characters.
When one or more of F, O or B are nil, they default to 1.
When FL is non-nil, delete trailing whitespace and then move point
to the beginning of the next line."
  (forward-char  (or f 1))
  (open-line     (or o 1))
  (backward-char (or b 1))
  (when fl
    (delete-trailing-whitespace (line-beginning-position) (line-end-position))
    (forward-line 1)))


;;;;; See README

;;;###autoload
(defun fancy-joiner-see-readme (&optional heading narrow)
  "Open fancy-joiner's README.org file.
Search for the file in fancy-joiner.el's directory.

If found, open it read-only.

If optional argument HEADING is passed, try to navigate to the
heading after opening it. HEADING should be a string.

If optional argument NARROW is non-nil, narrow to that heading.
This argument has no effect if HEADING is nil or not found."
  (interactive)
  (let ((readme fancy-joiner--readme-org))
    (if (file-exists-p readme)
        (let ((pr (make-progress-reporter
                   (format "Opening %s ... "
                           (abbreviate-file-name readme)))))
          (find-file-read-only readme)
          (when heading
            (fancy-joiner--goto-org-heading heading narrow))
          (progress-reporter-done pr))
      (message "Couldn't find %s's README.org" fancy-joiner--name))))

(defun fancy-joiner--goto-org-heading (heading &optional narrow)
  "Navigate to org HEADING and optionally NARROW to it."
  (let* ((hrx (format "^[*]+ %s" heading))
         (pos (save-match-data
                (save-excursion
                  (save-restriction
                    (widen)
                    (goto-char (point-max))
                    (re-search-backward hrx nil t 1))))))
    (when pos
      (widen)
      (goto-char pos)
      (if (and narrow (fboundp 'org-narrow-to-subtree))
          (org-narrow-to-subtree)
        (recenter-top-bottom 1))
      (when (fboundp 'outline-show-subtree)
        (outline-show-subtree))
      (when (fboundp 'org-flag-drawer)
        (save-excursion
          (forward-line 1)
          (org-flag-drawer t))))))


;;;;; See News

;;;###autoload
(defun fancy-joiner-see-news ()
  "See the News in fancy-joiner's README.org file."
  (interactive)
  (fancy-joiner-see-readme "News" 'narrow)
  (fancy-joiner--display-org-subtree))

(defun fancy-joiner--display-org-subtree ()
  "Selectively display org subtree."
  (let ((cmds '(outline-hide-subtree
                outline-show-children
                outline-next-heading
                outline-show-branches)))
    (and (fboundp (nth 0 cmds))
         (fboundp (nth 1 cmds))
         (fboundp (nth 2 cmds))
         (fboundp (nth 3 cmds))
         (mapc #'funcall cmds))))


;;;; Wrapping up

(provide 'fancy-joiner)

;; Local Variables:
;; coding:                     utf-8
;; indent-tabs-mode:           nil
;; sentence-end-double-space:  nil
;; outline-regexp:             ";;;;* "
;; End:

;;; fancy-joiner.el ends here
