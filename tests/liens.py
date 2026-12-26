"""Verifie que chaque lien relatif et chaque image des fichiers Markdown existent."""
import pathlib, re, sys

racine = pathlib.Path(__file__).resolve().parent.parent
erreurs = []
for f in racine.rglob('*.md'):
    for lien in re.findall(r'\]\((?!https?://|#)([^)#]+)', f.read_text(encoding='utf-8')):
        if not (f.parent / lien).exists():
            erreurs.append(f'{f.relative_to(racine)} : {lien}')
print('\n'.join(erreurs) or 'Tous les liens sont valides')
sys.exit(bool(erreurs))
