#!/bin/bash
#
# exam.sh - Relevé des ventes de cartes graphiques via l'API locale (port 5000).
# Chaque exécution ajoute à sales.txt : la date, puis une ligne "modèle:ventes"
# par modèle.

# Se placer dans le dossier du script : sales.txt est créé à côté de lui,
# quel que soit le dossier depuis lequel le script est lancé (cron compris).
cd "$(dirname "$0")" || exit 1

API_URL="http://0.0.0.0:5000"
MODELES="rtx3060 rtx3070 rtx3080 rtx3090 rx6700"

# Interroge l'API pour un modèle et écrit "modèle:ventes" dans sales.txt.
# En cas d'échec de l'API, on écrit NA plutôt qu'une valeur vide.
relever_modele() {
    local modele="$1"
    local ventes
    ventes=$(curl -s "$API_URL/$modele")
    echo "$modele:${ventes:-NA}" >> sales.txt
}

echo "$(date)" >> sales.txt

for modele in $MODELES; do
    relever_modele "$modele"
done
