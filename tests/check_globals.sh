#!/bin/sh
# =============================================================================
# Shadsun Photo Mode — tests/check_globals.sh (modèle Shadsun Gold Lens)
# Auteur : Tarak Ben Abda – novembre 2026
# FR : Liste les globales lues et écrites par le code de l'add-on (hors
#      bibliothèques) et échoue sur toute globale hors liste blanche.
# EN : Lists globals read/written by addon code; flags unknown ones.
# =============================================================================
ADDON="${1:-$(dirname "$0")/../ShadsunPhotoMode}"
ALLOW="next issecretvalue WorldFrame Screenshot PlaySound SOUNDKIT GetCameraZoom CameraZoomIn CameraZoomOut SaveView SetView MoveViewLeftStart MoveViewLeftStop GetUnitSpeed MouselookStart MouselookStop IsMouselooking GetCursorPosition GetZoneText GetSubZoneText UnitName GetRealmName C_Map UiMapPoint TomTom C_Timer time tonumber _G ShadsunPhotoMode_Binding C_Console ClearOverrideBindings ConsoleGetAllCommands CreateFrame GameTooltip GetBindingAction GetBindingKey GetBindingName GetBindingText GetBuildInfo GetCVar GetCVarBool GetCVarDefault GetCurrentBindingSet GetLocale HideUIPanel InCombatLockdown IsAltKeyDown IsControlKeyDown IsShiftKeyDown LibStub ReloadUI SaveBindings SetBinding SetCVar SetOverrideBindingClick Settings SettingsPanel SlashCmdList UIParent UISpecialFrames BINDING_HEADER_SHADSUNPHOTOMODE BINDING_NAME_SHADSUNPHOTOMODE_TOGGLE SLASH_SHADSUNPHOTOMODE1 SLASH_SHADSUNPHOTOMODE2 ShadsunPhotoModeDB ShadsunPhotoMode_Toggle ShadsunPhotoMode_OnAddonCompartmentClick ShadsunPhotoMode_OnAddonCompartmentEnter ShadsunPhotoMode_OnAddonCompartmentLeave date debugstack ipairs math pairs pcall print select string table tinsert tostring type wipe"
STATUS=0
for f in "$ADDON"/Core/*.lua "$ADDON"/UI/*.lua "$ADDON"/Locale/*.lua; do
  for g in $(luac5.1 -l -p "$f" | grep -E "[GS]ETGLOBAL" | sed -E 's/.*; (.*)$/\1/' | sort -u); do
    case " $ALLOW " in *" $g "*) ;; *) echo "GLOBALE INCONNUE : $g dans $f"; STATUS=1 ;; esac
  done
done
echo "Globales écrites :"
for f in "$ADDON"/Core/*.lua "$ADDON"/UI/*.lua; do
  luac5.1 -l -p "$f" | grep -E "SETGLOBAL" | sed -E 's/.*; (.*)$/  \1/' | sed "s|\$| ($(basename "$f"))|"
done
[ $STATUS -eq 0 ] && echo "Résultat : aucune globale inconnue." || echo "Résultat : globales à vérifier."
exit $STATUS
