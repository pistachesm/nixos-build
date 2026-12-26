#!/usr/bin/env bash
# WTF 0.7 — explorador interactivo de Nix y Linux
set -u
if [[ ${1:-} == --doctor ]]; then
 for c in jq fzf curl pandoc glow bat nix-search nix-locate tldr man info less elinks wl-copy; do if command -v "$c" >/dev/null; then printf "OK      %s\n" "$c"; else printf "MISSING %s\n" "$c"; fi; done
 for v in VISUAL EDITOR PAGER MANPAGER BROWSER WTF_PREVIEWER WTF_MARKDOWN_READER WTF_OPENER WTF_CLIPBOARD WTF_HTML_CONVERTER; do printf "%s=%s\n" "$v" "${!v:-<default>}"; done
 exit
fi
mode=all; plain=0; apps=0; limit=100; args=()
while (($#)); do
 case $1 in
 -c|--command) mode=command;; -p|--pkg) mode=pkg;; -s|--search) mode=search;;
 -n|--nix) mode=nix;; -H|--home) mode=home;; -d|--docs) mode=docs;; --learn|-l) mode=learn;; --wiki) mode=wiki;; --arch) mode=arch;; --history) mode=history;; --saved) mode=library;; --map) mode=map;;
 --apps) apps=1;; --limit) shift; limit=${1:-}; [[ $limit =~ ^[1-9][0-9]{0,3}$ ]] || { echo "Límite inválido" >&2; exit 2; };;
 --plain) plain=1;; -h|--help) echo 'wtf [--command|--pkg|--search|--nix|--home|--docs] [--plain] [--apps] [--limit N] consulta'; exit;;
 --) shift; args+=("$@"); break;; -*) echo "Opción desconocida: $1" >&2; exit 2;; *) args+=("$1");; esac; shift
done
q="${args[*]}"; [[ -n $q ]] || read -r -p 'WTF · Buscar: ' q; [[ -n $q ]] || exit 0
for dep in jq; do command -v "$dep" >/dev/null || { echo "Missing $dep" >&2; exit 1; }; done
if ((!plain)); then command -v fzf >/dev/null || { echo "Missing fzf" >&2; exit 1; }; fi
work=$(mktemp -d) || exit 1; trap 'rm -rf -- "$work"' EXIT
export WTF_WORK="$work"

has(){ command -v "$1" >/dev/null 2>&1; }
# Trusted user commands: shell syntax is allowed in environment preferences.
invoke(){ local cmd=$1; shift; bash -c "$cmd \"\$@\"" wtf "$@"; }
view(){ if ((plain)); then cat "$1"; else invoke "${PAGER:-less -R}" "$1" </dev/tty >/dev/tty; fi; }
notice(){ printf '%s\n' "$*" > "$work/notice"; view "$work/notice"; }
export WTF_PREVIEWER="${WTF_PREVIEWER:-bat --color=always --paging=never --style=plain}"


state=${XDG_DATA_HOME:-$HOME/.local/share}/wtf
mkdir -p "$state/notes" "$state/library"
touch "$state/history.jsonl" "$state/connections.jsonl"
export WTF_STATE="$state"
keys='ctrl-n,ctrl-left,ctrl-right,alt-m,alt-p,alt-c,alt-n,alt-h,alt-d,alt-x,alt-w,alt-a,ctrl-b,ctrl-x,ctrl-h,ctrl-o,f4,ctrl-y,ctrl-w,ctrl-r,f1'
picker(){
 local result key selection
 result=$(fzf --expect="$keys" --footer='^N Buscar · Alt+X Conceptos · ^B Guardar · F1 Ayuda' "$@") || return 1
 key=${result%%$'\n'*}; selection=${result#*$'\n'}
 if [[ -n $key ]]; then
  printf '%s\n%s\n' "$key" "$selection" > "$work/pending"
  return 1
 fi
 printf '%s\n' "$selection"
}
help_keys(){
 cat > "$work/help" <<'EOF'
Ctrl+N nueva búsqueda | Ctrl+← atrás | Ctrl+→ adelante | Alt+M menú
Alt+P paquetes | Alt+C comandos | Alt+N NixOS | Alt+H Home Manager
Alt+D documentación | Alt+X conceptos | Alt+W Wikipedia | Alt+A ArchWiki
Ctrl+B guardar | Ctrl+X nota | Ctrl+H historial | Ctrl+O biblioteca
F4 conexiones | Ctrl+Y copiar | Ctrl+W web | Ctrl+R actualizar | F1 ayuda
Enter abrir | Esc regresar
EOF
 view "$work/help"
}
# Retrieve full article HTML using MediaWiki parse, not TextExtracts.
article(){
 local api=$1 page=$2 dest=$3 link=$4 title=$5
 rm -f "$dest.body" "$dest.links"
 if ! has pandoc; then printf 'Install pandoc to read full articles.\n\nWEB: %s\n' "$link" > "$dest"; return; fi
 if curl -fsSL --max-time 35 -A 'WTF-terminal/0.7 (personal learning tool)' -G "$api" --data-urlencode 'action=parse' --data-urlencode "pageid=$page" --data-urlencode 'prop=text|links' --data-urlencode 'format=json' > "$work/article.json" && jq -er '.parse.text["*"]' "$work/article.json" > "$work/article.html" && invoke "${WTF_HTML_CONVERTER:-pandoc -f html -t gfm --wrap=none}" "$work/article.html" > "$dest.body"; then
  { printf '# %s\n\nWEB: %s\n\n' "$title" "$link"; cat "$dest.body"; } > "$dest"
  jq -r '.parse.links[]? | select(.ns==0 and has("exists")) | .["*"]' "$work/article.json" | sort -u > "$dest.links"
 else printf 'Article retrieval failed.\n\nWEB: %s\n' "$link" > "$dest"; fi
}
wiki_fetch(){
 local source=$1 api=$2 dir=$3
 if curl -fsSL --max-time 25 -A 'WTF-terminal/0.7 (personal learning tool)' -G "$api" --data-urlencode action=query --data-urlencode list=search --data-urlencode "srsearch=$q" --data-urlencode srlimit=20 --data-urlencode format=json > "$dir/$source.raw" 2> "$dir/$source.err" && jq -e '.query.search | type == "array"' "$dir/$source.raw" >/dev/null 2>&1; then
  jq -c --arg source "$source" --arg api "$api" '.query.search[] | select(.ns == 0) | . + {source:$source,api:$api}' "$dir/$source.raw" > "$dir/$source.rows"
  printf '%s: %s matches (retrieved)\n' "$source" "$(wc -l < "$dir/$source.rows")" > "$dir/$source.status"
 else printf '%s: request or API error\n' "$source" > "$dir/$source.status"; fi
}
learn(){
 local kind=$1 result id choice title link page api source i=0 dest status pid
 local dir="$work/learn"; local -a sources=() pids=()
 mkdir -p "$dir"; rm -f "$dir"/*.rows "$dir"/*.status; : > "$dir/menu"
 case $kind in arch) sources=(ArchWiki);; nixwiki) sources=(NixOS);; read) sources=(ArchWiki NixOS Wikipedia);; *) sources=(Wikipedia);; esac
 for source in "${sources[@]}"; do
  case $source in ArchWiki) api=https://wiki.archlinux.org/api.php;; NixOS) api=https://wiki.nixos.org/w/api.php;; Wikipedia) api=https://en.wikipedia.org/w/api.php;; esac
  wiki_fetch "$source" "$api" "$dir" & pids+=("$!")
 done
 for pid in "${pids[@]}"; do wait "$pid" || true; done
 status=$(cat "$dir"/*.status | paste -sd ';' -)
 for source in "${sources[@]}"; do
  [[ -f $dir/$source.rows ]] || continue
  while IFS= read -r result; do
   title=$(jq -r .title <<< "$result")
   # ArchWiki translated titles commonly end in a language suffix; deprioritize rather than discard.
   ((i+=1)); id="learn/$i"; page=$(jq -r .pageid <<< "$result"); api=$(jq -r .api <<< "$result")
   link="${api%/api.php}/index.php?curid=$page"
   printf '%s\t[%s] %s\n' "$id" "$source" "$title" >> "$dir/menu"
   jq --arg link "$link" '. + {fullurl:$link}' <<< "$result" > "$work/$id.json"
   printf '%s\n\nEnter: retrieve full article\n\nWEB: %s\n' "$title" "$link" > "$work/$id"
   rm -f "$work/$id.links"
  done < "$dir/$source.rows"
 done
 [[ -s $dir/menu ]] || { notice "No articles found. $status"; return; }
 if ((plain)); then cut -f2- "$dir/menu"; return; fi
 while choice=$(choose "$q · $status" < "$dir/menu"); do
  id=${choice%%$'\t'*}; title=$(jq -r .title "$work/$id.json"); page=$(jq -r .pageid "$work/$id.json"); link=$(jq -r .fullurl "$work/$id.json"); api=$(jq -r .api "$work/$id.json")
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/wtf/$(jq -r .source "$work/$id.json")-$page"
  mkdir -p "${cache%/*}"
  if [[ -s $cache && -z $(find "$cache" -mtime +7 -print) ]]; then cp "$cache" "$work/$id"; [[ ! -f $cache.links ]] || cp "$cache.links" "$work/$id.links"; else
   article "$api" "$page" "$work/$id" "$link" "$title"
   if [[ -s $work/$id.body ]]; then cp "$work/$id" "$cache"; [[ ! -f $work/$id.links ]] || cp "$work/$id.links" "$cache.links"; fi
  fi
  invoke "${WTF_MARKDOWN_READER:-glow -p}" "$work/$id" </dev/tty >/dev/tty
  choice=$(printf 'save\tSave article\nlinks\tExplore related articles\n' | picker --delimiter=$'\t' --with-nth=2 --header="$title") || { [[ ! -s $work/pending ]] || break; continue; }
  case ${choice%%$'\t'*} in save) dest=$(mktemp --suffix=.md "$state/library/article-XXXXXXXX"); cp "$work/$id" "$dest";; links) [[ -s $work/$id.links ]] || { notice 'No related articles available'; continue; }; choice=$(picker --header='Related articles' < "$work/$id.links") || { [[ ! -s $work/pending ]] || break; continue; }; printf 'query\n%s\n' "$choice" > "$work/pending"; break;; esac
 done
}

section(){
 local choice=""
 case $1 in
 read) choice=$(printf 'arch\tArchWiki\nnixwiki\tNixOS Wiki\ninfo\tGNU Info\ndocs\tLocal manuals\n' | picker --delimiter=$'\t' --with-nth=2 --header="Read · $q");;
 discover) choice=$(printf 'search\tRelated packages\npkg\tPackage attributes\ncommand\tExecutable providers\nproviders\tFile providers\n' | picker --delimiter=$'\t' --with-nth=2 --header="Discover · $q");;
 configure) choice=$(printf 'nix\tNixOS options\nhome\tHome Manager options\n' | picker --delimiter=$'\t' --with-nth=2 --header="Configure · $q");;
 remember) choice=$(printf 'history\tHistory\nlibrary\tLibrary\nmap\tConnections\n' | picker --delimiter=$'\t' --with-nth=2 --header="Remember · $q");;
 esac
 [[ -n $choice && ! -s $work/pending ]] && run "${choice%%$'\t'*}"
}
inspect(){ { printf 'Local system · %s\n\n' "$q"; type -a -- "$q" 2>/dev/null || true; printf '\nMatching installed profiles\n'; nix profile list 2>/dev/null | grep -iF -- "$q" || true; printf '\nMatching system units\n'; systemctl list-unit-files --no-pager 2>/dev/null | grep -iF -- "$q" || true; } > "$work/inspect"; view "$work/inspect"; }
memory(){
 local kind=$1 choice
 case $kind in
 history) choice=$(jq -r '.query' "$state/history.jsonl" | tac | awk '!seen[$0]++' | picker --header='Historial') || return; printf 'query\n%s\n' "$choice" > "$work/pending";;
 library) choice=$(find "$state/library" "$state/notes" -type f | picker --header='Biblioteca' --preview='cat -- {}') || return; view "$choice";;
 map) jq -r '"\(.from) → \(.to)"' "$state/connections.jsonl" > "$work/map"; view "$work/map";; esac
}

choose(){ picker --layout=reverse --border --delimiter=$'\t' --with-nth=2.. --preview='bash -c "$WTF_PREVIEWER \"\$1\"" wtf "$WTF_WORK"/{1}' --preview-window='right:60%:wrap' --header="$1"; }
packages(){
 local kind=$1 dir="$work/$1" row id label attr i=0 choice
 mkdir -p "$dir"; : > "$dir/menu"
 local description failures=0 successes=0
 : > "$dir/raw"; : > "$dir/error"
 # Escape Lucene reserved characters; quote each word for literal matching.
 description=$(jq -rn --arg q "$q" '$q | split(" ") | map(select(length>0) | @json | "package_description:" + .) | join(" AND ")')
 fetch() {
  if nix-search --json --max-results "$limit" "$@" > "$dir/part" 2>> "$dir/error"; then
   cat "$dir/part" >> "$dir/raw"; ((successes+=1))
  else ((failures+=1)); fi
 }
 printf 'Consultando catálogo remoto...\n' >&2
 case $kind in
 command) fetch --program "$q";;
 pkg) fetch --name "*$q*";;
 search) fetch --search "$q"; fetch --name "*$q*"; fetch --query-string "$description"; fetch --program "$q";;
 esac
 if ((failures)); then printf 'Aviso: %s consultas fallaron.\n' "$failures" >&2; cat "$dir/error" >&2; fi
 ((successes)) || return 1
 if ! jq -cs --arg q "$q" --argjson apps "$apps" '
  ($q | ascii_downcase) as $needle |
  reduce (.[] | select(.package_attr_name? != null)) as $p
    ({seen:{}, rows:[]}; if .seen[$p.package_attr_name] then . else .seen[$p.package_attr_name]=true | .rows += [$p] end) |
  .rows | to_entries | map(select($apps == 0 or ((.value.package_programs // []) | length)>0) |
    .value as $p | ($p.package_attr_name | ascii_downcase) as $attr |
    (($p.package_pname // "") | ascii_downcase) as $name |
    . + {score: ((if $attr == $needle or $name == $needle then 1000 elif ($attr | contains($needle)) or ($name | contains($needle)) then 100 else 0 end) +
      (if (($p.package_programs // []) | length)>0 then 150 else 0 end) +
      (if (($p.package_description // "") | ascii_downcase | contains($needle)) then 80 else 0 end) -
      (if ($attr | test("^(texlivepackages|python[0-9]*packages|haskellpackages|rpackages|perl[0-9]*packages|sbclpackages)\\.")) then 60 else 0 end))}) |
  sort_by([(-.score), .key]) | .[].value' "$dir/raw" > "$dir/rows"; then echo 'JSON inválido'; return 1; fi
 while IFS= read -r row; do
  ((i+=1)); id="$kind/$i"
  label=$(jq -r '[.package_attr_name,.package_pversion,.package_description] | map(. // "" | gsub("[\\t\\r\\n]";" ")) | join("  ·  ")' <<< "$row")
  printf '%s\t%s\n' "$id" "$label" >> "$dir/menu"
  jq -r '"ATRIBUTO: \(.package_attr_name)\nVERSIÓN: \(.package_pversion)\n\n\(.package_description // "")\n\nEJECUTABLES:\n\((.package_programs // []) | join("\n"))\n\nLICENCIA: \([.package_license[]?.fullName] | join(", "))\nWEB: \((.package_homepage // []) | join(", "))\nFUENTE: \(.package_position // "")\n\nNix: pkgs.\(.package_attr_name)\nCanal remoto: unstable"' <<< "$row" > "$work/$id"
  printf '%s\n' "$row" > "$work/$id.json"
 done < "$dir/rows"
 [[ -s $dir/menu ]] || { echo 'Sin coincidencias en el índice remoto.'; return; }
 if ((plain)); then cat "$dir/menu" | cut -f2-; return; fi
 while choice=$(choose "$q · Paquetes | Enter: ficha · Esc: regresar" < "$dir/menu"); do
  id=${choice%%$'\t'*}; package_detail "$id"
  [[ ! -s $work/pending ]] || break
 done
}
package_detail(){
 local id=$1 cmd choice row="$work/$1.json"
 local attr; attr=$(jq -r .package_attr_name "$row")
 while true; do
  choice=$(printf 'info\tMetadatos\nprograms\tDocumentación de ejecutables\n' | picker --delimiter=$'\t' --with-nth=2 --layout=reverse --border --header="$attr · Esc: regresar" --preview='cat -- "$WTF_WORK"/'"$id" --preview-window='right:65%:wrap') || break
  case ${choice%%$'\t'*} in info) view "$work/$id";; programs)
   cmd=$(jq -r '.package_programs[]?' "$row" | picker --prompt='Ejecutable > ') || { [[ ! -s $work/pending ]] || break; continue; }
   documentation "$cmd";; esac
 [[ ! -s $work/pending ]] || break
 done
}
documentation(){
 local term=$1
 { printf 'COMANDO: %s\n\n' "$term"; type -a -- "$term" 2>/dev/null || echo 'No instalado en PATH del script.'; printf '\nMANUAL\n'; MANPAGER=cat MANWIDTH=100 man -- "$term" 2>/dev/null || echo 'Sin manual local.'; printf '\nEJEMPLOS TLDR\n'; tldr -- "$term" 2>&1 || true; printf '\nMANUALES RELACIONADOS\n'; apropos -- "$term" 2>&1 || true; } > "$work/docs-result"
 view "$work/docs-result"
}
providers(){
 { printf 'Proveedores de /bin/%s\n\n' "$q"; nix-locate --whole-name --at-root "/bin/$q"; } > "$work/providers-result" 2>&1
 view "$work/providers-result"
}
options(){
 local kind=$1 flake=${WTF_FLAKE:-$HOME/Code/nixos-build} host=${WTF_HOST:-Zzy}
 local expr root query_json choice id i=0 row label
 query_json=$(jq -Rn --arg q "$q" '$q')
 root='opts'
 [[ $kind == home ]] && root='opts.home-manager.users.type.getSubOptions []'
 expr=$(cat <<'NIX'
opts: let
  query = builtins.fromJSON (builtins.readFile QUERYFILE);
  lower = s: builtins.replaceStrings
    (builtins.genList (i: builtins.substring i 1 "ABCDEFGHIJKLMNOPQRSTUVWXYZ") 26)
    (builtins.genList (i: builtins.substring i 1 "abcdefghijklmnopqrstuvwxyz") 26) s;
  contains = needle: hay: builtins.any (i: builtins.substring i (builtins.stringLength needle) hay == needle)
    (builtins.genList (i: i) (builtins.stringLength hay + 1));
  matches = s: contains (lower query) (lower s);
  safe = fallback: x: let r = builtins.tryEval (builtins.deepSeq x x); in if r.success then r.value else fallback;
  scalar = x: if builtins.isString x || builtins.isInt x || builtins.isFloat x || builtins.isBool x || x == null then x else "[valor complejo; no evaluado en detalle]";
  describe = p: v: {
    name = builtins.concatStringsSep "." p;
    path = p;
    description = safe "Descripción no disponible" (let d = v.description or ""; in if builtins.isString d then d else d.text or "");
    type = safe "desconocido" (v.type.description or "desconocido");
    default = if v ? default then safe "[no evaluable]" (scalar v.default) else "[sin valor predeterminado]";
    declarations = safe [] (map toString (v.declarations or []));
  };
  walk = depth: prefix: attrs: builtins.concatLists (map (n: let
    v = attrs.${n}; p = prefix ++ [n]; name = builtins.concatStringsSep "." p;
    hit = matches name;
    isOpt = builtins.isAttrs v && (v._type or "") == "option";
    expand = depth < 4 && (hit || contains (lower name) (lower query));
    sub = if expand && v ? type && v.type ? getSubOptions then
      let r = builtins.tryEval (v.type.getSubOptions p); in if r.success && builtins.isAttrs r.value then r.value else {} else {};
  in if n == "_module" then [] else if isOpt then
    (if hit then [ (describe p v) ] else []) ++ (if expand then walk (depth + 1) p sub else [])
  else if builtins.isAttrs v then walk depth p v else []) (builtins.attrNames attrs));
in walk 0 [] (ROOTOPTS)
NIX
 )
 printf '%s' "$query_json" > "$work/query.json"
 expr=${expr/QUERYFILE/$work/query.json}
 expr=${expr/ROOTOPTS/$root}
 printf 'Consultando opciones del flake local...\n' >&2
 if ! nix eval --impure --json "$flake#nixosConfigurations.$host.options" --apply "$expr" > "$work/options.json" 2> "$work/options-error"; then view "$work/options-error"; return; fi
 mkdir -p "$work/opt"; : > "$work/opt/menu"
 jq -c 'unique_by(.name) | .[]' "$work/options.json" > "$work/opt/rows" || return
 while IFS= read -r row; do
  ((i+=1)); id="opt/$i"
  label=$(jq -r '.name' <<< "$row")
  printf '%s\t%s\n' "$id" "$label" >> "$work/opt/menu"
  jq -r '"OPCIÓN: \(.name)\n\nTIPO: \(.type)\n\nDESCRIPCIÓN:\n\(.description)\n\nPREDETERMINADO: \(.default | tojson)\n\nDECLARACIONES:\n\(.declarations | join("\n"))"' <<< "$row" > "$work/$id"
 done < "$work/opt/rows"
 [[ -s $work/opt/menu ]] || { echo 'Sin opciones coincidentes.'; return; }
 if ((plain)); then while IFS=$'\t' read -r id label; do cat "$work/$id"; printf '\n---\n'; done < "$work/opt/menu"; return; fi
 while choice=$(choose "$q · Opciones $kind | Enter: ficha · Esc: regresar" < "$work/opt/menu"); do
  view "$work/${choice%%$'\t'*}"
  [[ ! -s $work/pending ]] || break
 done
}
run(){ case $1 in search|pkg|command) packages "$1";; docs) documentation "$q";; providers) providers;; nix|home) options "$1";; learn|wiki|arch|nixwiki|read) learn "$1";; history|library|map) memory "$1";; help) help_keys;; discover|configure|remember) section "$1";; info) info -- "$q";; inspect) inspect;; esac; }
if ((plain)); then
 if [[ $mode == all ]]; then run search; run command; run providers; run docs; else run "$mode"; fi
 exit
fi

# Navigation state: query history, section and pending key actions.
trail=("$q"); pos=0; screen=$mode
record(){ jq -cn --arg q "$q" --arg t "$(date -Is)" '{query:$q,time:$t}' >> "$state/history.jsonl"; }
record
new_query(){
 local next=$1 old=$q
 [[ -n $next ]] || return
 trail=("${trail[@]:0:$((pos+1))}" "$next"); ((pos+=1)); q=$next
 jq -cn --arg a "$old" --arg b "$q" '{from:$a,to:$b}' >> "$state/connections.jsonl"
 record
}
while true; do
 : > "$work/pending"
 if [[ $screen == all ]]; then
  choice=$(printf 'learn\tUnderstand — Concepts and fundamentals\nwiki\tExplore — Related articles and references\nread\tRead — Technical documentation\ndocs\tPractice — Commands and examples\ndiscover\tDiscover — Software and alternatives\nconfigure\tConfigure — NixOS and Home Manager\ninspect\tInspect — Local system\nremember\tRemember — Personal knowledge\nhelp\tHelp — Keyboard shortcuts\n' | picker --delimiter=$'\t' --with-nth=2 --layout=reverse --border --header="WTF · $q") && screen=${choice%%$'\t'*}
  [[ -s $work/pending || $screen != all ]] || break
 else
  run "$screen"
  [[ -s $work/pending ]] || { screen=all; continue; }
 fi
 [[ -s $work/pending ]] || continue
 { IFS= read -r key; IFS= read -r selection || true; } < "$work/pending"
 id=${selection%%$'\t'*}; selected_file=''
 if [[ $id =~ ^(search|pkg|command|opt|learn)/[0-9]+$ && -f $work/$id ]]; then selected_file="$work/$id"; fi
 case $key in
 ctrl-n) read -r -p 'Nueva búsqueda: ' next </dev/tty; new_query "$next"; screen=all;;
 query) new_query "$selection"; screen=all;;
 ctrl-left) if ((pos>0)); then ((pos-=1)); q=${trail[pos]}; fi; screen=all;;
 ctrl-right) if ((pos+1<${#trail[@]})); then ((pos+=1)); q=${trail[pos]}; fi; screen=all;;
 alt-m) screen=all;; alt-p) screen=search;; alt-c) screen=command;; alt-n) screen=nix;; alt-h) screen=home;; alt-d) screen=docs;; alt-x) screen=learn;; alt-w) screen=wiki;; alt-a) screen=arch;;
 ctrl-h) screen=history;; ctrl-o) screen=library;; f4) screen=map;; f1) help_keys;; ctrl-r) :;;
 ctrl-b) dest=$(mktemp "$state/library/reference-XXXXXXXX"); { printf 'Consulta: %s\nFecha: %s\n\n' "$q" "$(date -Is)"; if [[ -n $selected_file ]]; then cat "$selected_file"; else printf '%s\n' "$selection"; fi; } > "$dest";;
 ctrl-x) dest=$(mktemp "$state/notes/note-XXXXXXXX"); printf '# %s\n\n' "$q" > "$dest"; invoke "${VISUAL:-${EDITOR:-nvim}}" "$dest" </dev/tty >/dev/tty;;
 ctrl-y) if [[ -n $selected_file ]]; then invoke "${WTF_CLIPBOARD:-wl-copy}" < "$selected_file"; else printf '%s' "$q" | invoke "${WTF_CLIPBOARD:-wl-copy}"; fi;;
 ctrl-w) url=''; if [[ -n $selected_file ]]; then url=$(sed -n 's/^WEB: \(https\?:\/\/[^ ,]*\).*/\1/p' "$selected_file" | head -n1); fi; if [[ -n $url ]]; then invoke "${WTF_OPENER:-${BROWSER:-elinks}}" "$url" </dev/tty >/dev/tty; else notice 'No URL available'; fi;;
 esac
done
