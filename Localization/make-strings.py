#!/usr/bin/env python3
"""Builds fr.lproj/Localizable.strings from the fr-part*.txt files.

Each line of a part file is `English text => Texte français`. The English side
is exactly the string the app uses as its key (SwiftUI's Text("...") looks it
up as is; %@ and %lld stand for interpolated values). \\u{2026}-style escapes
are turned into the real character. Run it from anywhere:

    python3 Localization/make-strings.py
"""
import glob, os, re, sys

here = os.path.dirname(os.path.abspath(__file__))

def unescape(s):
    return re.sub(r'\\u\{([0-9A-Fa-f]+)\}', lambda m: chr(int(m.group(1), 16)), s)

def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')

def interpolations(s):
    """Swift's \\(expression), parentheses balanced, becomes %@. None if cut short."""
    out, i = '', 0
    while i < len(s):
        if s.startswith('\\(', i):
            depth, j = 1, i + 2
            while j < len(s) and depth:
                depth += (s[j] == '(') - (s[j] == ')')
                j += 1
            if depth:
                return None
            out += '%@'
            i = j
        else:
            out += s[i]
            i += 1
    return out

pairs = {}
for path in sorted(glob.glob(os.path.join(here, 'fr-part*.txt'))):
    for n, line in enumerate(open(path, encoding='utf8'), 1):
        line = line.rstrip('\n')
        if not line.strip() or line.startswith('#'):
            continue
        if ' => ' not in line:
            sys.exit(f'{path}:{n}: no " => "')
        en, fr = line.split(' => ', 1)
        en = interpolations(en)
        if en is None:
            continue
        pairs[unescape(en)] = fr

# SwiftUI looks an interpolated Text("Close \\(n) Tabs") up as "Close %lld Tabs"
# for an Int and "Close %@ Tabs" for a String; FrenchLayer reads either. Each
# entry written with %@ is therefore also written with %lld, and the other way.
for en, fr in list(pairs.items()):
    if '%@' in en:
        pairs.setdefault(en.replace('%@', '%lld'), fr.replace('%@', '%lld'))
    elif '%lld' in en:
        pairs.setdefault(en.replace('%lld', '%@'), fr.replace('%lld', '%@'))

out = os.path.join(here, 'fr.lproj')
os.makedirs(out, exist_ok=True)
with open(os.path.join(out, 'Localizable.strings'), 'w', encoding='utf8') as f:
    f.write('/* Traduction française de Search. Générée par make-strings.py. */\n')
    for en in sorted(pairs):
        f.write(f'"{esc(en)}" = "{esc(pairs[en])}";\n')
print(len(pairs), 'textes')
