# Search en français — comment ça marche, comment mettre à jour

Ce dépôt est un **fork** de [driceroland/Search](https://github.com/driceroland/Search) (licence MIT).
Il ajoute l'interface en français sans toucher au cœur de l'app.

## Ce qui a été ajouté (et seulement ça)

| Fichier | Rôle |
|---|---|
| `Localization/fr-part*.txt` | Les traductions (`English => Français`, une par ligne). **C'est ici qu'on corrige un texte.** |
| `Localization/make-strings.py` | Génère `Localization/fr.lproj/Localizable.strings` à partir des fichiers ci-dessus. |
| `Sources/Search/FrenchLayer.swift` | Traduit les textes qu'AppKit/SwiftUI affichent sans passer par la table (menus, alertes, `Text(variable)`…). Ne fait rien si le Mac n'est pas en français. |
| `Sources/Search/Links.swift` | **1 ligne** ajoutée : `FrenchLayer.install()`. |
| `build.sh` | **~12 lignes** ajoutées : copie `fr.lproj` dans l'app et déclare le français. |

Tout le reste est le code de l'éditeur, inchangé.

## Récupérer les mises à jour de l'éditeur sans perdre le français

```bash
cd "/Users/rebdan/DEV/SEARCH BROWSER/Search"
git fetch upstream
git merge upstream/main          # vos ajouts restent, ceux de l'éditeur arrivent
```

* Pas de conflit dans 99 % des cas : vos fichiers sont séparés.
* Un conflit possible : `Links.swift` ou `build.sh`, seulement si l'éditeur modifie exactement les mêmes lignes. Garder les deux versions (la leur + vos lignes « fork »).
* Ensuite, pousser sur votre fork : `git push`.

## Traduire les nouveaux textes d'une mise à jour

L'éditeur ajoute parfois des textes anglais. Ils s'affichent simplement en anglais tant qu'ils ne sont pas traduits (rien ne casse). Pour les traduire :

1. Ajouter des lignes `English text => Texte français` dans un `Localization/fr-part*.txt` (la partie anglaise est exactement le texte du code ; `%@` remplace une valeur insérée).
2. `python3 Localization/make-strings.py`

## Recompiler et installer

```bash
cd "/Users/rebdan/DEV/SEARCH BROWSER/Search"
./build.sh                                   # ~5 à 8 minutes, produit build/Search.app
osascript -e 'tell application id "com.officecommun.search" to quit'
rm -rf /Applications/Search.app && ditto build/Search.app /Applications/Search.app && open /Applications/Search.app
```

Prérequis : Xcode et macOS 14 ou plus récent.

## Pourquoi l'auto-mise à jour de l'éditeur ne vous écrase pas

Votre build est signé « ad-hoc » (pas par Office Commun). L'updater de Search refuse de remplacer une app qui n'est pas signée par la même équipe que le nouveau build (voir `Updater.swift`, `Refused.unsignedHere`). Vous restez donc sur votre version jusqu'à ce que vous recompiliez après avoir fusionné `upstream/main`.

## Revenir à la version officielle

Une copie de l'app officielle 1.0.26 est dans `../Sauvegarde-Search-officiel-1.0.26` (à côté de ce dossier). Pour revenir : renommer ce dossier en `Search.app` et le glisser dans `/Applications`.
