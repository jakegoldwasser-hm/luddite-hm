#!/usr/bin/env bash
# Turns Luddite's page (luddite/index.html in jakegoldwasser/jake-goldwasser-2026)
# into Luddite HM's: the name with the Horace Mann shield and BETA, its own icon, Terms and Privacy pages,
# sign-in only for @horacemann.org accounts, and the administrators' link
# (hm-admin.js).
# Usage: ./hm.sh luddite.html > index.html
# Stops with an error if Luddite has changed so that a step no longer fits,
# so the sync never publishes a page that isn't Luddite HM's.
set -euo pipefail
src="$1"
tmp="$(mktemp)"
cp "$src" "$tmp"

step() { # step <name> <perl substitution>
  before="$(shasum < "$tmp")"
  perl -0pi -e "$2" "$tmp"
  if [ "$before" = "$(shasum < "$tmp")" ]; then echo "hm.sh: step '$1' no longer fits Luddite's page" >&2; exit 1; fi
}

step title       's#<title>Luddite</title>#<title>Luddite HM</title>#'
step wordmark    's#class="wordmark">Luddite</h#class="wordmark">Luddite <img class="hm" src="hm-shield.svg" alt="HM"><span class="beta">BETA</span></h#g'
step beta-style  's#(\n  \.wordmark \{ font-family: Rokkitt[^\n]*)#$1\n  .wordmark .beta { font: 600 0.22em/1 var(--ui); letter-spacing: .08em; color: var(--muted); vertical-align: super; margin-left: .3em; }\n  .wordmark .hm { height: .8em; width: auto; vertical-align: baseline; }#'
# The icon is Luddite HM's own favicon.svg (Horace Mann's shield with a green L), kept in this repository; a new
# address so browsers don't keep showing Luddite's pen.
step icon        's#href="favicon\.svg\?v=\d+"#href="favicon.svg?v=hm1"#'
step highlight  's#src="/selection-highlight\.js#src="selection-highlight.js#'
step terms       's#href="\.\./terms\.html"#href="terms.html"#g'
# Google's account chooser offers Horace Mann accounts first...
step hd-hint     's#(use_fedcm_for_prompt: true, itp_support: true)#$1, hd: '\''horacemann.org'\''#'
# ...and anyone else is signed straight back out.
step hm-only     's#(\n(\s*)me = data\.luddite;\n)#$1$2if (!/\@horacemann\\.org\$/i.test(me.email || '\'''\'')) { signOut(); \$('\''signInNote'\'').textContent = '\''Luddite HM is only for Horace Mann accounts. Sign in with your \@horacemann.org address.'\''; return; }\n#'

# Phones: grading has to work on a teacher's phone (nothing else in Luddite HM needs to).
# 1. The writing session page, where grading starts: its Live comments box sat over the page, so on a phone it
#    starts as its bubble.
step dock-phone  's#var dockMin = load\('\''luddite\.dockMin'\''\) === '\''1'\'';#var dockMin = load('\''luddite.dockMin'\'') === '\''1'\'' || (load('\''luddite.dockMin'\'') === null && matchMedia('\''(max-width: 700px)'\'').matches);#'
# 2. A writing session's buttons sat beside its title, crushing it to a word a line and running off the screen;
#    and grading's close button hung off the right edge.
export HM_PHONE_CSS='
  @media (max-width: 700px) {
    .screen .head { flex-direction: column; align-items: stretch; }
    .screen .head .row { justify-content: flex-start; }
    #roomScreen .head { grid-template-columns: minmax(0, 1fr); gap: 8px; }
    #roomScreen .head > .row { flex-wrap: wrap; padding-top: 0; }
    #roomScreen .head > .row .menu .pop { left: 0; right: auto; }
    #markScreen .markrow { flex-wrap: wrap; }
    #markScreen .markrow #markPrev, #markScreen .markrow #markNext { width: auto; padding-left: 14px; padding-right: 14px; }
  }
'
step phone-css   's#</head>#<style>$ENV{HM_PHONE_CSS}</style>\n</head>#'

# Horace Mann administrators get "Administrator" at the top, linking to admin.html.
step hm-admin   's#</body>(?!.*</body>)#<script src="hm-admin.js" defer></script>\n</body>#s'

cat "$tmp"
rm -f "$tmp"
