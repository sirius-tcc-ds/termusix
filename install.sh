#!/data/data/com.termux/files/usr/bin/bash

echo "Instalando dependências do termusix..."
pkg update -y
pkg install python mpv jq fzf curl -y
pip install -U yt-dlp

echo "Instalando termusix..."
cp termusix $PREFIX/bin/termusix
chmod +x $PREFIX/bin/termusix

echo "Instalação concluída! Digite 'termusix' para iniciar."
