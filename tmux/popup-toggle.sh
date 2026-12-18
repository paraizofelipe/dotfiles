#!/usr/bin/env bash
# Popup persistente genérico: roda <comando> numa sessão tmux dedicada (marcada
# com @popup) e só reanexa nas próximas aberturas. A mesma tecla dentro do popup
# apenas desanexa (ver .tmux.conf), mantendo o app carregado em background.
#
# Uso: popup-toggle.sh [-p] [-l] <nome> [comando]
#   -p  uma sessão por diretório (sufixo com o $PWD), para apps que dependem do cwd
#   -l  reinicia o comando quando ele termina e esconde o popup (apps one-shot,
#       ex.: pickers fzf, que assim já ficam prontos para a próxima abertura)
#   sem comando: abre o shell padrão do tmux
set -euo pipefail

per_dir=0
loop=0
while getopts "pl" opt; do
  case "$opt" in
    p) per_dir=1 ;;
    l) loop=1 ;;
    *) exit 2 ;;
  esac
done
shift $((OPTIND - 1))

name="popup-${1:?nome da sessão obrigatório}"
cmd="${2:-}"

if ((per_dir)); then
  hash="$(printf '%s' "$PWD" | md5sum | cut -c1-8)"
  # Nomes de sessão não aceitam "." nem ":".
  dir="${PWD##*/}"
  name="$name-${dir//[^A-Za-z0-9_-]/_}-$hash"
fi

if ! tmux has-session -t "=$name" 2>/dev/null; then
  if ((loop)); then
    cmd="while :; do $cmd; tmux detach-client -s '=$name'; done"
  fi
  # set-option na mesma sequência do new-session: `-t =<sessão>` falha no tmux 3.7.
  tmux new-session -d -s "$name" -c "$PWD" ${cmd:+"$cmd"} \; \
    set-option status off \; \
    set-option @popup 1
fi

# Sem TMUX no env: dentro do popup ele aponta para o cliente pai e o attach recusaria.
exec env -u TMUX tmux attach-session -t "=$name"
