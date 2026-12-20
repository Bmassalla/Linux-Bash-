# Examen Linux & Bash

Projet réalisé dans le cadre du module **Linux & Bash** (DataScientest, parcours Data Engineer).

Le script récupère toutes les minutes le nombre de ventes de cinq modèles de cartes graphiques, exposé par une petite API locale, et les enregistre dans un fichier texte.

## Contenu du dépôt

```
exam_MASS/
├── exam_bash/
│   ├── exam.sh      # script de collecte
│   ├── sales.txt    # relevés de ventes
│   └── cron.txt     # tâche cron associée
└── exam_jq/
    └── bonus/       # partie optionnelle (jq)
```

## Partie Bash

### L'API

L'API est fournie sous forme d'archive. Elle écoute sur `http://0.0.0.0:5000` et renvoie, pour chaque modèle, le nombre de ventes de la minute en cours :

| Route | Modèle |
|---|---|
| `/rtx3060` | RTX 3060 |
| `/rtx3070` | RTX 3070 |
| `/rtx3080` | RTX 3080 |
| `/rtx3090` | RTX 3090 |
| `/rx6700` | RX 6700 |

Mise en place :

```bash
wget --no-cache https://dst-de.s3.eu-west-3.amazonaws.com/bash_fr/api.tar
tar -xvf api.tar
chmod +x api
./api &
```

### Le script `exam.sh`

- Une fonction `recuperer` interroge l'API avec `curl -s` pour un modèle donné et écrit `modele:nombre` dans `sales.txt`.
- Une boucle `for` appelle cette fonction pour les cinq modèles.
- La date de chaque relevé est écrite avant les ventes avec `echo "$(date)" >> sales.txt`.
- Les droits d'exécution sont `-rwx---r-x` (`chmod 705`).
- Les chemins sont absolus (`/home/ubuntu/exam_MASS/exam_bash/`), afin que le script fonctionne aussi lorsqu'il est lancé par cron.

Exécution manuelle :

```bash
cd exam_bash
./exam.sh
cat sales.txt
```

### Format de `sales.txt`

Chaque relevé est composé de la date, puis d'une ligne par modèle :

```
Thu Nov 19 21:36:45 UTC 2026
rtx3060:3
rtx3070:10
rtx3080:10
rtx3090:7
rx6700:9
```

### La tâche cron

Le fichier `cron.txt` contient :

```
* 7-21 * 3,6,11 1-5 /home/ubuntu/exam_MASS/exam_bash/exam.sh
```

Le script s'exécute toutes les minutes, de 7h à 21h, en mars, juin et novembre, du lundi au vendredi.

| Champ | Valeur | Signification |
|---|---|---|
| minute | `*` | toutes les minutes |
| heure | `7-21` | de 7h à 21h |
| jour du mois | `*` | tous les jours |
| mois | `3,6,11` | mars, juin, novembre |
| jour de la semaine | `1-5` | du lundi au vendredi |

Installation de la tâche :

```bash
crontab exam_bash/cron.txt
crontab -l
```

## Partie jq (optionnelle)

Le dossier `exam_jq/bonus` est prévu pour les résultats de la partie jq (traitement du fichier `people.json`). Cette partie étant optionnelle, elle n'est pas détaillée ici.

## Prérequis

- Une machine Linux (Ubuntu) avec accès à Internet pour télécharger l'API
- `curl` : `sudo apt install curl`
- `jq` pour la partie optionnelle : `sudo apt install jq`
- Un accès SSH à la VM et `scp` pour récupérer l'archive du rendu

## Rendu

```bash
tar -cvf exam_MASS.tar exam_MASS
scp -i data_enginering_machine.pem ubuntu@VOTRE_IP:~/exam_MASS.tar .
```

L'archive `exam_MASS.tar` est ensuite déposée dans l'onglet « Mes Exams ».
