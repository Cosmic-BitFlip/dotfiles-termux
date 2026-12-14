#!/bin/bash
# example.sh: lê a ponte tx-touch-log e detecta gestos simples
# Exemplo: deslize de 3 dedos para a esquerda/direita troca de workspace

FIFO="/data/data/com.termux/files/usr/var/run/tx-home/touchbridge.fifo"

if [ ! -p "$FIFO" ]; then
    echo "Erro: ponte de toque nao existe"
    exit 1
fi

# Variáveis para tracking de gestos
START_X=0 START_Y=0 CURRENT_X=0 CURRENT_Y=0 START_TIME=0
FINGER_COUNT=0

echo "Monitorando eventos da ponte de toque (Ctrl+C para sair)..."

while true; do
    # Lê um evento da FIFO (não bloqueante com timeout)
    EVENT=$(timeout 0.1 cat "$FIFO" 2>/dev/null || echo "")
    
    if [ -z "$EVENT" ]; then
        continue
    fi
    
    # Parseia o evento: <timestamp_ms> <down|move|up|cancel> <id> <x> <y> <pressure>
    read -r TS ACTION ID X Y PRESS <<< "$EVENT"
    
    case "$ACTION" in
        down)
            START_TIME=$TS
            FINGER_COUNT=$ID
            START_X=$X
            START_Y=$Y
            CURRENT_X=$X
            CURRENT_Y=$Y
            echo " - Down: finger $ID at ($X, $Y)"
            ;;
        move)
            CURRENT_X=$X
            CURRENT_Y=$Y
            # Detecta swipe horizontal de 3 dedos
            if [ "$FINGER_COUNT" = "3" ]; then
                DELTA_X=$(( CURRENT_X - START_X ))
                # Swipe para esquerda (delta negativo grande)
                if [ "$DELTA_X" -lt -100 ]; then
                    echo " -> Swipe esquerda detectado! Mudando workspace..."
                    # Aqui chamaria o comando do mango para trocar workspace
                    # ex: tx-ctl dispatch view,3
                fi
                # Swipe para direita (delta positivo grande)
                if [ "$DELTA_X" -gt 100 ]; then
                    echo " -> Swipe direita detectado! Mudando workspace..."
                fi
            fi
            echo " - Move: finger $ID at ($X, $Y)"
            ;;
        up)
            echo " - Up: finger $ID at ($X, $Y)"
            FINGER_COUNT=0
            ;;
        cancel)
            echo " - Cancel: finger $ID"
            FINGER_COUNT=0
            ;;
    esac
done
