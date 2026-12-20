#!/bin/bash
# =============================================================================
# exam.sh - Relevé des ventes de cartes graphiques
# =============================================================================
#
# QUE FAIT CE SCRIPT ?
#   Il interroge une API locale (port 5000) qui indique, pour cinq modèles de
#   cartes graphiques, le nombre de ventes de la minute en cours. Il ajoute
#   ensuite ces chiffres à la fin du fichier sales.txt.
#
# PRÉREQUIS
#   - L'API doit être lancée (voir setup.sh ou le README).
#   - curl doit être installé :  sudo apt install curl
#
# UTILISATION
#   ./exam.sh
#   Chaque exécution AJOUTE un relevé à sales.txt : rien n'est effacé.
#   Pour voir le résultat :  cat sales.txt
#
# FORMAT PRODUIT (6 lignes ajoutées à chaque exécution)
#   Thu Nov 19 21:36:45 UTC 2026     <- date du relevé
#   rtx3060:3                        <- modèle:nombre de ventes
#   rtx3070:10
#   rtx3080:10
#   rtx3090:7
#   rx6700:9
#
# EXÉCUTION AUTOMATIQUE
#   Ce script est lancé toutes les minutes par cron (voir cron.txt).
# =============================================================================


# --- 1. Se placer dans le dossier du script ----------------------------------
# $0 est le chemin du script, dirname en extrait le dossier. Ainsi sales.txt est
# toujours créé à côté du script, que l'on lance le script à la main ou via cron
# (cron démarre dans un autre dossier). "|| exit 1" arrête le script si le
# changement de dossier échoue.
cd "$(dirname "$0")" || exit 1


# --- 2. Réglages -------------------------------------------------------------
# Adresse de l'API : 0.0.0.0 désigne la machine locale, 5000 est le port.
API_URL="http://0.0.0.0:5000"

# Liste des modèles interrogés. Chaque nom est aussi la route de l'API
# (par exemple http://0.0.0.0:5000/rtx3060).
MODELES="rtx3060 rtx3070 rtx3080 rtx3090 rx6700"


# --- 3. Fonction : relever un modèle -----------------------------------------
# Reçoit un nom de modèle en argument (c'est $1), demande son nombre de ventes
# à l'API, puis écrit la ligne "modèle:ventes" dans sales.txt.
#
#   - "local" limite les variables à la fonction, elles ne polluent pas le reste.
#   - curl -s est silencieux : il n'affiche ni barre de progression ni erreur.
#   - $(...) récupère le résultat de la commande dans une variable.
#   - ">>" ajoute à la fin du fichier (alors que ">" l'écraserait).
#   - ${ventes:-NA} vaut NA si ventes est vide, par exemple si l'API est
#     arrêtée. On évite ainsi une ligne incomplète comme "rtx3060:".
relever_modele() {
    local modele="$1"
    local ventes
    ventes=$(curl -s "$API_URL/$modele")
    echo "$modele:${ventes:-NA}" >> sales.txt
}


# --- 4. Programme principal --------------------------------------------------
# D'abord la date du relevé (ligne imposée par l'énoncé de l'examen).
echo "$(date)" >> sales.txt

# Ensuite une boucle sur les cinq modèles : à chaque tour, "modele" prend la
# valeur suivante de la liste et on appelle la fonction avec cette valeur.
for modele in $MODELES; do
    relever_modele "$modele"
done
