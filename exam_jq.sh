#!/bin/bash
#
# exam_jq.sh - Partie jq de l'examen (people.json).
# Usage : ./exam_jq.sh > res_jq.txt
#
# Les réponses interprétées (questions 1, 2 et 4) sont calculées à partir des
# résultats : aucune valeur n'est écrite à la main.

cd "$(dirname "$0")" || exit 1
mkdir -p bonus

URL="https://dst-de.s3.eu-west-3.amazonaws.com/bash_fr/people.json"
[ -f people.json ] || wget -q "$URL" -O people.json

# Fichier de travail : people.json est normalement un tableau JSON. S'il s'agit
# d'un flux d'objets (un document par ligne), on le met sous forme de tableau.
DATA="people.json"
if [ "$(jq -r type people.json | head -n 1)" != "array" ]; then
    jq -s 'map(if type == "array" then .[] else . end)' people.json > .people_array.json
    DATA=".people_array.json"
fi

# Affiche un filtre sur une seule ligne dans les lignes "Commande :".
compact() { echo "$1" | tr -s '[:space:]' ' '; }

# Identifiant d'un personnage : champ id, sinon url, sinon name.
IDOF='def idof: (.id // .url // .name);'

# ---------------------------------------------------------------- Filtres jq
F1='.[] | {name, nb_attributs: (keys | length)}'
F2='[.[] | select(.birth_year == "unknown")] | length'
F3='.[] | "\(.created[0:10]) \(.name)"'
F4="$IDOF"' [.[] | select(.birth_year != "unknown" and .birth_year != null)]
    | group_by(.birth_year)[] | select(length > 1)
    | [.[] | idof] as $ids
    | range(0; $ids | length) as $i
    | range($i + 1; $ids | length) as $j
    | [$ids[$i], $ids[$j]]'
F5='.[] | select((.films | length) > 0)
    | "\([.films[0] | tostring | scan("[0-9]+")] | last) \(.name)"'

# ---------------------------------------------------------------- Questions
echo "1. Affichez le nombre d'attributs par document ainsi que l'attribut name (12 premières lignes)"
jq -c "$F1" "$DATA" | head -n 12
echo "Commande : jq -c '$F1' people.json | head -n 12"
NB_ATTR=$(jq -r '[.[] | keys | length] | unique
    | if length == 1 then "chaque document contient \(.[0]) attributs"
      else "le nombre varie selon les documents : \(map(tostring) | join(", "))" end' "$DATA")
LISTE_ATTR=$(jq -r '.[0] | keys | join(", ")' "$DATA")
echo "Réponse : $NB_ATTR ($LISTE_ATTR)"
echo -e "\n---------------------------------\n"

echo "2. Combien y a-t-il de valeurs \"unknown\" pour l'attribut birth_year ?"
jq "$F2" "$DATA" | tail -n 1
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
NB_PAIRES=$(jq -c "$F4" "$DATA" | wc -l)
echo "Réponse : $NB_PAIRES paire(s) de personnages partagent le même birth_year (les valeurs unknown sont ignorées)"
echo -e "\n---------------------------------\n"

echo "5. Numéro du premier film de chaque personnage suivi de son nom (10 premières lignes)"
jq -r "$F5" "$DATA" | head -n 10
echo "Commande : jq -r '$(compact "$F5")' people.json | head -n 10"
echo -e "\n---------------------------------\n"

# -------------------------------------------------------------------- Bonus
echo -e "\n----------------BONUS----------------\n"

# 6. Supprimer les documents dont height n'est pas un nombre
jq 'map(select((.height | tostring) | test("^[0-9]+(\\.[0-9]+)?$")))' "$DATA" > bonus/people_6.json

# 7. Transformer height en nombre
jq 'map(.height |= tonumber)' bonus/people_6.json > bonus/people_7.json

# 8. Garder les personnages dont la taille est entre 156 et 171
jq 'map(select(.height >= 156 and .height <= 171))' bonus/people_7.json > bonus/people_8.json

# 9. Plus petit individu, affiché sous la forme "<nom> is <taille> tall"
jq -r 'min_by(.height) | "\(.name) is \(.height) tall"' bonus/people_8.json > bonus/people_9.txt
