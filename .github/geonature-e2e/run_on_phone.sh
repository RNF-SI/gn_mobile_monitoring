#!/bin/bash
# Scénarios réels sur un téléphone branché en USB, contre le GeoNature monté
# par up.sh. Contrairement à run_scenarios.sh (fait pour la CI et l'émulateur),
# l'APK est construit par gradlew avec un JDK 17, puis lancé par
# `flutter drive` : `flutter test` prend sinon le JDK par défaut du poste,
# trop récent pour le build Android.
#
# Usage : run_on_phone.sh <dossier_journaux> <codes_modules>...
#   un run par argument, ex. :
#   run_on_phone.sh ~/e2e_logs/218 POPAmphibien,POPReptile stom nidif_gypa
# Variables :
#   DEVICE          appareil adb (défaut : le premier branché)
#   GEONATURE_PORT  port du serveur (5000)
#   SCENARIO        cible (integration_test/scenarios_real/all_scenarios_test.dart)
#   PERM_PROFILES   comptes du banc des droits (#257), ex. perm_lecteur,perm_moi
#   PLATFORM        android-arm64 (téléphone) ou android-x64 (émulateur)
#   JAVA_HOME_17    JDK 17 (/usr/lib/jvm/java-17-openjdk-amd64)
#
# Résultat : une ligne par run dans <dossier_journaux>/summary.txt
# (rc=0 : tout est passé), le détail dans run_<modules>.log.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
LOGDIR=${1:?dossier des journaux}; shift
mkdir -p "$LOGDIR"; LOGDIR=$(cd "$LOGDIR" && pwd)
PORT=${GEONATURE_PORT:-5000}
SCENARIO=${SCENARIO:-integration_test/scenarios_real/all_scenarios_test.dart}
PLATFORM=${PLATFORM:-android-arm64}
JDK=${JAVA_HOME_17:-/usr/lib/jvm/java-17-openjdk-amd64}
DEVICE=${DEVICE:-$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')}
APP=org.reserves_naturelles.monitoring
[ -n "$DEVICE" ] || { echo "Aucun appareil adb branché"; exit 1; }
cd "$ROOT"

# Le build modifie android/gradle.properties : on le remet en l'état à la fin.
cp android/gradle.properties "$LOGDIR/gradle.properties.bak"
# La demande d'autorisation de localisation bloquerait l'écran : on l'accorde
# en continu, l'app étant réinstallée à chaque run.
( while true; do
    for perm in ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION; do
      adb -s "$DEVICE" shell pm grant "$APP" "android.permission.$perm" 2>/dev/null
    done; sleep 0.5
  done ) &
WATCHER=$!
trap 'kill $WATCHER 2>/dev/null; cp "$LOGDIR/gradle.properties.bak" "$ROOT/android/gradle.properties"' EXIT

b64() { printf '%s' "$1" | base64 -w0; }
status=0
for codes in "$@"; do
  log="$LOGDIR/run_${codes//,/+}.log"
  defines=$(b64 "TEST_SERVER_URL=http://localhost:$PORT"),$(b64 TEST_USERNAME=admin),$(b64 TEST_PASSWORD=admin),$(b64 "TEST_MODULE_CODES=$codes"),$(b64 TEST_WITH_UPLOAD=true)${PERM_PROFILES:+,$(b64 "TEST_PERMISSION_PROFILES=$PERM_PROFILES")}
  echo "=== $codes $(date +%T)" | tee -a "$LOGDIR/summary.txt"
  (cd android && JAVA_HOME="$JDK" ./gradlew app:assembleDebug -q \
     -Ptarget="$ROOT/$SCENARIO" -Pdart-defines="$defines" -Ptarget-platform="$PLATFORM") > "$log" 2>&1 \
     || { echo "BUILD KO $codes" | tee -a "$LOGDIR/summary.txt"; status=1; continue; }
  # Le câble USB peut décrocher : on attend l'appareil et on repose la
  # redirection de port (perdue au rebranchement) avant chaque essai ; un
  # run interrompu par une déconnexion est relancé une fois.
  for attempt in 1 2; do
    timeout 600 adb -s "$DEVICE" wait-for-device
    adb -s "$DEVICE" reverse tcp:"$PORT" tcp:"$PORT"
    start=$(wc -l < "$log")
    timeout 2400 flutter drive --driver=test_driver/integration_test.dart --target="$SCENARIO" \
       -d "$DEVICE" --use-application-binary=build/app/outputs/flutter-apk/app-debug.apk >> "$log" 2>&1
    rc=$?
    tail -n +"$start" "$log" | grep -qE "Service has disappeared|device '$DEVICE' not found|Lost connection to device" || break
    echo "déconnexion pendant $codes (essai $attempt)" | tee -a "$LOGDIR/summary.txt"
    echo "===== RELANCE après déconnexion =====" >> "$log"
  done
  [ "$rc" -eq 0 ] || status=1
  echo "rc=$rc $codes $(date +%T) $(grep -E '[0-9]+:[0-9]+ \+[0-9]+' "$log" | tail -1 | sed 's/.*\(..:.. +\)/\1/' | cut -c1-120)" | tee -a "$LOGDIR/summary.txt"
done
echo DONE >> "$LOGDIR/summary.txt"
exit $status
