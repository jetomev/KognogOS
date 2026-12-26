# KognogOS prompt identity.
#
# Tide chooses its OS icon in _tide_detect_os, which reads ID=kognogos,
# does not recognise it, and falls through to ID_LIKE=arch -- so the
# prompt wears the Arch logo. That icon is not an image: Nerd Fonts
# patches ~3,600 glyphs into the private-use area of JetBrainsMono, and
# the Arch logo is just the character U+F303.
#
# Until ttf-kognogos-symbols ships the real emblem as its own glyph, this
# stands in with md-chevron_triple_up -- three stacked chevrons, the
# emblem's silhouette, in white.
#
# GLOBAL rather than universal on purpose: tide keeps its own values as
# universal variables and `tide configure` rewrites them. A global shadows
# a universal for the session, so this survives a reconfigure instead of
# being silently reverted.
set -g tide_os_icon 󰶼
set -g tide_os_color FFFFFF
set -g tide_os_bg_color 303030

# A plain text console (TERM=linux, #12): its font holds ~256 characters and its 16
# colours make tide's grey blocks into mismatched bands. There the prompt keeps the
# desktop's items and order, in characters that font has: a white ▲ for the emblem,
# words or plain marks for the icons, no powerline arrows, no blocks behind the text,
# the console's own colours by name (Javier's test, Fri 12/04/2026: as close to the
# desktop as that font allows). Elsewhere, nothing changes.
#
# Only looks are set here, never the item lists: tide copies the lists into universal
# variables shared with every desktop terminal, so a list set here would leak there.
# These globals reach the prompt because tide draws it in a fresh fish that reads this
# file again, with the same TERM.
if test "$TERM" = linux
    set -g tide_os_icon '▲'
    set -g tide_os_color brwhite
    for side in left right
        set -g tide_{$side}_prompt_prefix ''
        set -g tide_{$side}_prompt_suffix ''
        set -g tide_{$side}_prompt_separator_same_color ' '
        set -g tide_{$side}_prompt_separator_diff_color ' '
    end
    set -g tide_prompt_icon_connection ' '
    set -g tide_prompt_color_frame_and_connection brblack
    set -g tide_character_icon '>'
    set -g tide_character_vi_icon_default '<'
    set -g tide_character_vi_icon_replace R
    set -g tide_character_vi_icon_visual V
    set -g tide_character_color green
    set -g tide_character_color_failure red
    set -g tide_pwd_icon ''
    set -g tide_pwd_icon_home ''
    set -g tide_pwd_icon_unwritable '(read-only)'
    set -g tide_pwd_color_anchors brcyan
    set -g tide_pwd_color_dirs cyan
    set -g tide_pwd_color_truncated_dirs brblack
    set -g tide_git_icon 'git:'
    set -g tide_git_color_branch green
    set -g tide_git_color_dirty yellow
    set -g tide_git_color_staged yellow
    set -g tide_git_color_untracked blue
    set -g tide_git_color_upstream green
    set -g tide_git_color_stash green
    set -g tide_git_color_conflicted red
    set -g tide_git_color_operation red
    set -g tide_status_icon ok
    set -g tide_status_icon_failure x
    set -g tide_status_color green
    set -g tide_status_color_failure red
    set -g tide_cmd_duration_icon ''
    set -g tide_cmd_duration_color brblack
    set -g tide_jobs_icon '&'
    set -g tide_jobs_color green
    set -g tide_time_color brblack
    set -g tide_context_color_default yellow
    set -g tide_context_color_root red
    set -g tide_context_color_ssh yellow
    # the tools' items show only inside a project of theirs: a short word for the icon
    for pair in aws:aws bun:bun crystal:cr direnv:env distrobox:box docker:docker \
            elixir:ex gcloud:gcloud go:go java:java kubectl:k8s nix_shell:nix node:node \
            php:php pulumi:pulumi python:py ruby:rb rustc:rs terraform:tf toolbox:tbox \
            zig:zig private_mode:private shlvl:shlvl
        string split : $pair | read -l -L item word
        set -g tide_{$item}_icon $word
    end
    for item in os pwd git status cmd_duration jobs context time aws bun crystal direnv \
            distrobox docker elixir gcloud go java kubectl nix_shell node php pulumi \
            python ruby rustc terraform toolbox zig private_mode shlvl vi_mode
        set -g tide_{$item}_bg_color normal
    end
    set -g tide_git_bg_color_unstable normal
    set -g tide_git_bg_color_urgent normal
    set -g tide_status_bg_color_failure normal
end
