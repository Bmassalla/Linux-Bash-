#!/bin/bash
# =============================================================================
# exam_jq.sh - Partie jq de l'examen (fichier people.json)
# =============================================================================
#
# QUE FAIT CE SCRIPT ?
#   Il répond à 5 questions sur le fichier people.json avec l'outil jq, puis
#   fabrique quatre fichiers "bonus" dans le dossier bonus/.
#
# PRÉREQUIS
#   - jq et wget installés :  sudo apt install jq wget
#   - people.json est téléchargé automatiquement s'il est absent.
#
# UTILISATION
#   ./exam_jq.sh > res_jq.txt
#   Le résultat (questions, commandes et réponses) est écrit dans res_jq.txt.
#
# POUR CHAQUE QUESTION, LE RÉSULTAT CONTIENT
#   1. l'énoncé de la question
#   2. le résultat de la commande jq
#   3. la commande utilisée ("Commande : ...")
#   4. une réponse rédigée ("Réponse : ...") pour les questions 1, 2 et 4.
#      Les chiffres de ces réponses sont calculés par le script : rien n'est
#      écrit à la main.
#
# RAPPEL SUR JQ
#   jq lit du JSON et applique un "filtre". Les filtres sont enchaînés avec |
#   comme dans un shell. Éléments utilisés ci-dessous :
#     .[]            parcourt chaque élément d'un tableau
#     .name          lit l'attribut "name"
#     select(...)    garde l'élément si la condition est vraie
#     length         compte les éléments (ou les caractères d'un texte)
#     keys           liste les noms d'attributs d'un objet
#     group_by(...)  regroupe les éléments qui ont la même valeur
#   Options : -c affiche chaque résultat sur une ligne, -r retire les guillemets.
# =============================================================================

# Se placer dans le dossier du script : people.json et bonus/ sont à côté de lui.
cd "$(dirname "$0")" || exit 1
mkdir -p bonus


# --- Préparation des données -------------------------------------------------
URL="https://dst-de.s3.eu-west-3.amazonaws.com/bash_fr/people.json"

# Télécharge le fichier uniquement s'il n'existe pas déjà.
[ -f people.json ] || wget -q "$URL" -O people.json

# Les filtres ci-dessous attendent un tableau JSON [ {...}, {...} ]. Si le fichier
# est un simple flux d'objets (un par ligne), on le convertit en tableau dans un
# fichier de travail caché. "jq -s" lit tout le flux d'un coup.
DATA="people.json"
if [ "$(jq -r type people.json | head -n 1)" != "array" ]; then
    jq -s 'map(if type == "array" then .[] else . end)' people.json > .people_array.json
    DATA=".people_array.json"
fi

# Affiche un filtre sur une seule ligne dans les lignes "Commande :".
compact() { echo "$1" | tr -s '[:space:]' ' '; }

# Identifiant d'un personnage : champ id, sinon url, sinon name.
# L'opérateur // prend la première valeur qui existe.
IDOF='def idof: (.id // .url // .name);'


# --- Les filtres jq, rangés dans des variables --------------------------------

# Q1 : pour chaque personnage, un objet avec son nom et son nombre d'attributs.
#      keys donne la liste des attributs, length les compte.
F1='.[] | {name, nb_attributs: (keys | length)}'

# Q2 : on garde les personnages dont birth_year vaut "unknown", puis on les
#      compte. Les crochets [ ... ] rassemblent les résultats dans un tableau.
F2='[.[] | select(.birth_year == "unknown")] | length'

# Q3 : .created ressemble à "2014-12-09T13:50:51.644000Z". [0:10] garde les
#      10 premiers caractères, donc "2014-12-09" (année-mois-jour).
F3='.[] | "\(.created[0:10]) \(.name)"'

# Q4 : personnages nés en même temps = même birth_year (on ignore "unknown").
#      1. on écarte les birth_year inconnus
#      2. group_by(.birth_year) regroupe les personnages de même année
#      3. select(length > 1) garde les groupes de 2 personnages ou plus
#      4. on récupère les ids de chaque groupe dans $ids
#      5. range génère toutes les combinaisons de 2 ids ($i < $j)
F4="$IDOF"' [.[] | select(.birth_year != "unknown" and .birth_year != null)]
    | group_by(.birth_year)[] | select(length > 1)
    | [.[] | idof] as $ids
    | range(0; $ids | length) as $i
    | range($i + 1; $ids | length) as $j
    | [$ids[$i], $ids[$j]]'

# Q5 : .films est une liste d'adresses du type ".../films/3/". On prend la
#      première (.films[0]), on extrait ses nombres avec scan("[0-9]+"), et on
#      garde le dernier (le numéro du film). On ignore les personnages sans film.
F5='.[] | select((.films | length) > 0)
    | "\([.films[0] | tostring | scan("[0-9]+")] | last) \(.name)"'


# --- Questions ----------------------------------------------------------------
echo "1. Affichez le nombre d'attributs par document ainsi que l'attribut name (12 premières lignes)"
jq -c "$F1" "$DATA" | head -n 12            # head -n 12 : seulement 12 lignes
echo "Commande : jq -c '$F1' people.json | head -n 12"
# Réponse : on calcule la liste des nombres d'attributs distincts (unique).
# S'il n'y en a qu'un, tous les documents ont le même nombre d'attributs.
NB_ATTR=$(jq -r '[.[] | keys | length] | unique
    | if length == 1 then "chaque document contient \(.[0]) attributs"
      else "le nombre varie selon les documents : \(map(tostring) | join(", "))" end' "$DATA")
LISTE_ATTR=$(jq -r '.[0] | keys | join(", ")' "$DATA")
echo "Réponse : $NB_ATTR ($LISTE_ATTR)"
echo -e "\n---------------------------------\n"

echo "2. Combien y a-t-il de valeurs \"unknown\" pour l'attribut birth_year ?"
jq "$F2" "$DATA" | tail -n 1                # tail -n 1 : isole la dernière ligne
echo "Commande : jq '$F2' people.json | tail -n 1"
NB_UNKNOWN=$(jq "$F2" "$DATA" | tail -n 1)
echo "Réponse : $NB_UNKNOWN personnages ont un birth_year inconnu (\"unknown\")"
echo -e "\n---------------------------------\n"

echo "3. Date de création (année-mois-jour) et nom de chaque personnage (10 premières lignes)"
jq -r "$F3" "$DATA" | head -n 10
echo "Commande : jq -r '$F3' people.json | head -n 10"
echo -e "\n---------------------------------\n"

echo "4. Paires d'ids des personnages nés en même temps"
jq -c "$F4" "$DATA"
echo "Commande : jq -c '$(compact "$F4")' people.json"
# wc -l compte les lignes : une paire par ligne.
NB_PAIRES=$(jq -c "$F4" "$DATA" | wc -l)
echo "Réponse : $NB_PAIRES paire(s) de personnages partagent le même birth_year (les valeurs unknown sont ignorées)"
echo -e "\n---------------------------------\n"

echo "5. Numéro du premier film de chaque personnage suivi de son nom (10 premières lignes)"
jq -r "$F5" "$DATA" | head -n 10
echo "Commande : jq -r '$(compact "$F5")' people.json | head -n 10"
echo -e "\n---------------------------------\n"


# --- Bonus --------------------------------------------------------------------
# Chaque étape lit le fichier produit par l'étape précédente. Les résultats sont
# redirigés (>) vers des fichiers : rien n'est ajouté à res_jq.txt.
echo -e "\n----------------BONUS----------------\n"

# 6. Supprimer les personnages dont height n'est pas un nombre (par exemple
#    "unknown"). map(select(...)) applique le filtre à chaque élément du tableau.
#    test("^[0-9]+...$") vérifie que le texte ne contient que des chiffres.
jq 'map(select((.height | tostring) | test("^[0-9]+(\\.[0-9]+)?$")))' "$DATA" > bonus/people_6.json

# 7. Transformer height en nombre : "172" devient 172.
#    |= modifie l'attribut en place, tonumber convertit le texte en nombre.
jq 'map(.height |= tonumber)' bonus/people_6.json > bonus/people_7.json

# 8. Garder les personnages dont la taille est entre 156 et 171 (inclus).
jq 'map(select(.height >= 156 and .height <= 171))' bonus/people_7.json > bonus/people_8.json

# 9. Le plus petit individu : min_by(.height) le trouve, puis on construit la
#    phrase "<nom> is <taille> tall". Sortie en texte brut (-r) dans un .txt.
jq -r 'min_by(.height) | "\(.name) is \(.height) tall"' bonus/people_8.json > bonus/people_9.txt
