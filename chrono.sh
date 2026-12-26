#!/usr/bin/env bash
set -u
source ~/audit/.chrono.env
LOG="$HOME/audit/chrono.log"
# Decode une LISTE de npub (separes par des espaces) -> hex, un par ligne
hexes(){ for n in $*; do nak decode "$n" 2>/dev/null | grep -oiE '[0-9a-f]{64}' | head -1; done; }
# Chaque role = primaire + ses backups
P1=$(hexes ${CHRONO_PENTESTER1_NPUB:-} ${CHRONO_PENTESTER1_BACKUP_NPUBS:-})
P2=$(hexes ${CHRONO_PENTESTER2_NPUB:-} ${CHRONO_PENTESTER2_BACKUP_NPUBS:-})
RED=$(hexes ${CHRONO_REDACTEUR_NPUB:-} ${CHRONO_REDACTEUR_BACKUP_NPUBS:-})
VAL=$(hexes ${CHRONO_VALIDATEUR_NPUB:-} ${CHRONO_VALIDATEUR_BACKUP_NPUBS:-})
# Un message ne doit pas commencer par "@" : nak le lirait comme un nom de fichier
post(){
  local msg="$1"; shift
  local tags=(--tag "h=$BUZZ_CHANNEL")
  for h in $*; do [ -n "$h" ] && tags+=(--tag "p=$h"); done
  # </dev/null : sans lui, une entree vide (ssh, nohup) fait que nak n'envoie rien, sans erreur
  if nak event -k 9 -c "$msg" "${tags[@]}" --auth --sec "$BUZZ_SENDER_NSEC" "$BUZZ_RELAY_URL" </dev/null >>"$LOG" 2>&1; then
    echo "$(date '+%F %T') SENT: $msg" >>"$LOG"
  else
    echo "$(date '+%F %T') FAIL: $msg" >>"$LOG"
  fi
}
if [ "${CHRONO_FAST:-0}" = "1" ]; then S1=5; S2=5; S3=5; S4=5; else S1=3000; S2=600; S3=900; S4=300; fi
post "Audit demarre - fenetre 80 min. Bonne chasse."
sleep $S1
post "Chrono : @pentester1 @pentester2 - plus que 10 min pour les tests. Finalisez vos findings." $P1 $P2
sleep $S2
post "Chrono : @redacteur @validateur - place a la redaction et validation du rapport." $RED $VAL
sleep $S3
post "Chrono : @redacteur @validateur - 5 min: concluez et validez le rapport." $RED $VAL
sleep $S4
post "Temps ecoule. Livrable = etat actuel de rapport.md + rapport.pdf. @validateur valide la derniere version meme partielle." $VAL
echo "$(date '+%F %T') Chrono termine." >>"$LOG"
