#!/data/data/com.termux/files/usr/bin/bash

# ==========================================
# TERMUSIX - Front-end de música para Termux
# Dependências: yt-dlp, mpv, jq (opcional: fzf)
# ==========================================

# Cores
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# Quantidade de resultados por busca
LIMIT=10

# Verifica dependências
check_deps() {
    for cmd in yt-dlp mpv jq; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo -e "${RED}[ERRO]${NC} O comando '$cmd' não está instalado."
            echo "Instale com: pkg install $cmd (ou pip install yt-dlp)"
            exit 1
        fi
    done
}

banner() {
    clear
    echo -e "${CYAN}${BOLD}"
    echo "  __                              _      "
    echo " / /____  _________ ___  __  ____(_)  __ "
    echo "/ __/ _ \/ ___/ __ \`__ \/ / / / / / |/_/ "
    echo "/ /_/  __/ /  / / / / / / /_/ / / />  <   "
    echo "\__/\___/_/  /_/ /_/ /_/\__,_/_/_/_/|_|   "
    echo -e "${NC}"
    echo -e "  ${YELLOW}YouTube Music CLI Player • Termux${NC}"
    echo "------------------------------------------"
}

play_track() {
    local url="$1"
    local title="$2"

    echo ""
    echo -e "${GREEN}▶ Reproduzindo:${NC} ${BOLD}$title${NC}"
    echo -e "${CYAN}Controles:${NC} [Espaço] Pausar | [←/→] Avançar/Voltar | [9/0] Volume | [q] Sair da música"
    echo "------------------------------------------"

    # Reproduz apenas áudio usando o mpv integrado ao yt-dlp
    mpv --no-video \
        --ytdl-format="bestaudio/best" \
        --force-seekable=yes \
        --title="$title" \
        "$url"
}

search_and_play() {
    local query="$1"
    echo ""
    echo -e "${YELLOW}Buscando '${query}'...${NC}"

    # Busca no YouTube e retorna JSON formatado (rápido com --flat-playlist)
    local results
    results=$(yt-dlp "ytsearch${LIMIT}:${query}" \
        --flat-playlist \
        --dump-json \
        --no-warnings 2>/dev/null | \
        jq -r '"\(.id)|\(.title)|\(.uploader // "Desconhecido")|\(.duration_string // "??:??")"' )

    if [[ -z "$results" ]]; then
        echo -e "${RED}Nenhum resultado encontrado.${NC}"
        sleep 2
        return
    fi

    local selected_line=""

    # Se tiver fzf instalado, usa seleção interativa com setas
    if command -v fzf >/dev/null 2>&1; then
        selected_line=$(echo "$results" | awk -F'|' '{printf "%-45.45s | %-20.20s | %s | %s\n", $2, $3, $4, $1}' | \
            fzf --prompt="Selecione a música > " \
                --height=60% \
                --border \
                --reverse \
                --with-nth=1,2,3 \
                --delimiter='|' \
                --header="ENTER: Tocar | ESC: Cancelar")

        if [[ -n "$selected_line" ]]; then
            local id title
            id=$(echo "$selected_line" | awk -F'|' '{gsub(/^ +| +$/, "", $4); print $4}')
            title=$(echo "$selected_line" | awk -F'|' '{gsub(/^ +| +$/, "", $1); print $1}')
            play_track "https://music.youtube.com/watch?v=${id}" "$title"
        fi
    else
        # Fallback: menu numérico clássico se não houver fzf
        local -a ids=()
        local -a titles=()
        local i=1

        echo ""
        while IFS='|' read -r id title uploader duration; do
            ids+=("$id")
            titles+=("$title")
            printf "${CYAN}%2d)${NC} %-42.42s ${YELLOW}[%s]${NC} - %s\n" "$i" "$title" "$duration" "$uploader"
            ((i++))
        done <<< "$results"

        echo ""
        echo -e "${CYAN} 0)${NC} Nova busca"
        read -rp "Escolha o número da música: " choice

        if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice < i )); then
            local idx=$((choice - 1))
            play_track "https://music.youtube.com/watch?v=${ids[$idx]}" "${titles[$idx]}"
        fi
    fi
}

# Início
check_deps

while true; do
    banner
    echo -e "Digite o nome da música/artista (ou ${RED}q${NC} para sair):"
    read -rp "> " input

    if [[ "$input" == "q" || "$input" == "Q" || "$input" == "exit" ]]; then
        echo -e "${CYAN}Até mais!${NC}"
        exit 0
    elif [[ -z "$input" ]]; then
        continue
    else
        search_and_play "$input"
    fi
done
