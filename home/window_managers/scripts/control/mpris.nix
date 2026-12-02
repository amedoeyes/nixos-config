{
  writeShellScriptBin,
  lib,
  libnotify,
  mprisctl,
}:
writeShellScriptBin "mpris" ''
  function convert_time {
    local micro min sec

    micro="$1"
    min=$((micro / 60000000))
    sec=$((micro / 1000000 % 60))

    awk -v min="$min" -v sec="$sec" 'BEGIN { printf "%02d:%02d", min, sec }'
  }

  function notify {
    local -A metadata

    while IFS= read -r line; do
      metadata[''${line%%: *}]=''${line#*: }
    done <<<"$(${lib.getExe mprisctl} metadata)"

    ${lib.getExe' libnotify "notify-send"} -a "mpris" \
      "''${metadata[xesam:title]}" \
      "''${metadata[xesam:artist]}''${metadata[xesam:album]:+\n''${metadata[xesam:album]}}" \
      -i "''${metadata[mpris:artUrl]}" \
      -u low -t 2000
  }

  function notify_progress {
    local -A metadata properties

    while IFS= read -r line; do
      metadata[''${line%%: *}]=''${line#*: }
    done <<<"$(${lib.getExe mprisctl} metadata)"
    while IFS= read -r line; do
      properties[''${line%%: *}]=''${line#*: }
    done <<<"$(${lib.getExe mprisctl} player-properties)"

    ${lib.getExe' libnotify "notify-send"} -a "mpris" \
      "''${metadata[xesam:title]}" \
      "''${metadata[xesam:artist]}''${metadata[xesam:album]:+\n''${metadata[xesam:album]}}\n$([[ ''${properties[PlaybackStatus]} == Playing ]] && printf "" || printf "") $(convert_time "''${properties[Position]}") / $(convert_time "''${metadata[mpris:length]}")" \
      -i "''${metadata[mpris:artUrl]}" \
      -h int:value:$((properties[Position] * 100 / metadata[mpris:length])) \
      -u low -t 2000
  }

  function notify_volume {
    local -A metadata properties

    while IFS= read -r line; do
      metadata[''${line%%: *}]=''${line#*: }
    done <<<"$(${lib.getExe mprisctl} metadata)"
    while IFS= read -r line; do
      properties[''${line%%: *}]=''${line#*: }
    done <<<"$(${lib.getExe mprisctl} player-properties)"

    ${lib.getExe' libnotify "notify-send"} -a "control" \
      "''${metadata[xesam:title]}" \
      "''${metadata[xesam:artist]}''${metadata[xesam:album]:+\n''${metadata[xesam:album]}}\n<b>Volume $(awk -v v="''${properties[Volume]}" 'BEGIN { printf "%d", v*100 + 0.5 }')%</b>" \
      -i "''${metadata[mpris:artUrl]}" \
      -h int:value:$(awk -v v="''${properties[Volume]}" 'BEGIN { printf "%d", v*100 + 0.5 }') \
      -u low -t 2000
  }

  function increment_volume {
    ${lib.getExe mprisctl} set-volume 0.05+
    notify_volume
  }

  function decrement_volume {
    ${lib.getExe mprisctl} set-volume 0.05-
    notify_volume
  }

  function seek_backward {
    ${lib.getExe mprisctl} seek -- -5000000
    notify_progress
  }

  function seek_forward {
    ${lib.getExe mprisctl} seek 5000000
    notify_progress
  }

  function play {
    ${lib.getExe mprisctl} play
    notify_progress
  }

  function pause {
    ${lib.getExe mprisctl} pause
    notify_progress
  }

  function play-pause {
    ${lib.getExe mprisctl} play-pause
    notify_progress
  }


  function stop {
    ${lib.getExe mprisctl} stop
  }

  function next {
    ${lib.getExe mprisctl} next
    notify
  }

  function previous {
    ${lib.getExe mprisctl} previous
    notify
  }

  function next_player {
    ${lib.getExe mprisctl} next-player
    notify
  }

  function previous_player {
    ${lib.getExe mprisctl} previous-player
    notify
  }

  case "$1" in
  increment-volume) increment_volume ;;
  decrement-volume) decrement_volume ;;
  seek-backward) seek_backward ;;
  seek-forward) seek_forward ;;
  play) play ;;
  pause) pause ;;
  play-pause) play-pause ;;
  stop) stop ;;
  next) next ;;
  previous) previous ;;
  next-player) next_player ;;
  previous-player) previous_player ;;
  notify) notify ;;
  notify-progress) notify_progress ;;
  esac
''
