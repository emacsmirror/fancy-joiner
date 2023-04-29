#!/usr/bin/env bash

# SPDX-FileCopyrightText:  © flandrew <https://keyoxide.org/191F5B3E212EF1E515C19918AF32B9A5C1CCCB2D>
# SPDX-License-Identifier: GPL-3.0-or-later

#

# These two functions should convert into one another (except for extra blank
# lines, unnecessary semicolons at eol, choice of pipe-at-eol, etc.)

fun() { ((42<21)) || { echo "Fancy Joiner is great!"; [[ "A" == "A" ]] && echo "use-package fancy-joiner"; case "$#" in 0) echo Hello ;; *) echo World; esac; echo "That’s it." ;}; if ((4>2)); then echo Hello; elif ((40<2)); then echo World; else :; fi; echo things & echo more things; echo less things; for num in 10 100 1000; do echo "${#num}"; done; [[ "Fancy Joiner is great" ]] && { (seq 3; echo "..."; echo "Get Fancy Joiner") | sed '$ s/$/ right now!/' ;} || (echo "Let’s check some pipes"; echo things | tr -d s | sed 's/$/y/'; echo "Let’s check some more pipes"; echo things | tr -d s | sed 's/$/y/') ;}

fun() {
    ((42<21)) || {
        echo "Fancy Joiner is great!"
        [[ "A" == "A" ]] &&
            echo "use-package fancy-joiner"
        case "$#" in
            0) echo Hello ;;
            *) echo World
        esac
        echo "That’s it."
    }
    if ((4>2))
    then echo Hello
    elif ((40<2))
    then echo World
    else :
    fi
    echo things &
    echo more things;
    echo less things
    for num in 10 100 1000
    do echo "${#num}"
    done
    [[ "Fancy Joiner is great" ]] && {
        (seq 3
         echo "..."
         echo "Get Fancy Joiner") |
            sed '$ s/$/ right now!/'
    } || (
        echo "Let’s check some pipes"
        echo things \
            | tr -d s \
            | sed 's/$/y/'
        echo "Let’s check some more pipes"
        echo things |
            tr -d s |
            sed 's/$/y/'
    )
}

# From this example, a tentative formalization of when NOT to add semicolons
# when a line is joined is when one of these happen:
#
# - looking at
#    ) (next space removed)
#
# - looking back
#    ( (next space removed)
#    \ (which is then removed with any previous spaces)
#    ; (which is then removed with any previous spaces)
#    &
#    &&
#    ||
#    |
#    \bin
#    \bdo
#    \bthen
#    \belse
#    \belif
#    {
