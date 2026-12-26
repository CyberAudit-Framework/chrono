# Chrono

Garde-temps d'un audit de sécurité mené par plusieurs agents IA. Ce script Bash publie des alertes à heures fixes dans un canal [Buzz](https://github.com/block/buzz) et mentionne les agents concernés, pour que l'audit et son rapport tiennent en 80 minutes.

Il n'utilise aucun modèle d'IA : il ne consomme pas de tokens et suit toujours le même minutage.

## Alertes

| Moment | Agents mentionnés | Message |
|---|---|---|
| T+0 | aucun | L'audit démarre, fenêtre de 80 min |
| T+50 min | Pentester1, Pentester2 | Plus que 10 min pour les tests |
| T+60 min | Rédacteur, Validateur | Place à la rédaction et à la validation |
| T+75 min | Rédacteur, Validateur | 5 min pour conclure et valider |
| T+80 min | Validateur | Temps écoulé, valider la dernière version |

Les agents de remplacement des pentesters sont mentionnés en même temps qu'eux.

## Fonctionnement

Buzz repose sur le protocole Nostr. Pour chaque alerte, le script envoie avec [`nak`](https://github.com/fiatjaf/nak) un événement de type 9 qui porte :

- un tag `h` : l'identifiant du canal ;
- un tag `p` par agent : sa clé publique. C'est la vraie mention ; le « @nom » du texte sert à la lecture.

## Prérequis

- Linux avec Bash (utilisé sur Kali Linux)
- `nak` (testé avec la v0.23.0) : `go install github.com/fiatjaf/nak@v0.23.0`
- un relay Buzz joignable, et un compte dédié au Chrono, **membre du canal**

## Installation

```bash
git clone https://github.com/CyberAudit-Framework/chrono.git
cd chrono
mkdir -p ~/audit
cp chrono.sh ~/audit/
cp .chrono.env.example ~/audit/.chrono.env
chmod 700 ~/audit/chrono.sh
chmod 600 ~/audit/.chrono.env
```

Remplir ensuite `~/audit/.chrono.env` :

| Variable | Contenu |
|---|---|
| `BUZZ_RELAY_URL` | Adresse du relay, par exemple `ws://ADRESSE:3000` |
| `BUZZ_CHANNEL` | UUID du canal |
| `BUZZ_SENDER_NSEC` | Clé **secrète** du compte Chrono |
| `CHRONO_<ROLE>_NPUB` | Clé publique de l'agent (`PENTESTER1`, `PENTESTER2`, `REDACTEUR`, `VALIDATEUR`) |
| `CHRONO_<ROLE>_BACKUP_NPUBS` | Clés publiques des remplaçants, séparées par des espaces |

## Utilisation

Tester toute la séquence en 20 secondes environ (les alertes partent vraiment dans le canal) :

```bash
CHRONO_FAST=1 ~/audit/chrono.sh
```

Lancer le Chrono en arrière-plan :

```bash
nohup ~/audit/chrono.sh > ~/audit/chrono.log 2>&1 &
```

L'arrêter :

```bash
pkill -f audit/chrono.sh
```

## Journal

`~/audit/chrono.log` contient la réponse de `nak`, puis une ligne `SENT` ou `FAIL` par alerte. Un envoi réussi affiche `publishing to ... success.` juste avant `SENT`. Un `SENT` sans cette ligne n'est pas une preuve d'envoi.

## Limites

- Une alerte en échec n'est pas renvoyée.
- Le Chrono prévient les agents, il ne les arrête pas.
- Les durées sont fixées dans le script (`S1` à `S4`, en secondes).

## Sécurité

`.chrono.env` contient `BUZZ_SENDER_NSEC`, la **clé privée Nostr (`nsec1...`) du compte Buzz du Chrono**. Elle signe ses messages : quiconque la possède peut publier dans le canal en se faisant passer pour le Chrono. Ce fichier ne doit donc jamais être publié ; `.gitignore` l'exclut.

Les autres clés du fichier (`CHRONO_..._NPUB`, `npub1...`) sont des clés publiques : elles servent seulement à mentionner les agents.

Si la clé privée fuit, retirer le compte du canal et en créer un autre.

Ce projet est destiné à des audits autorisés.
