# Ponte de toque
FIFO: $PREFIX/var/run/tx-home/touchbridge.fifo (o app escreve sem bloquear; sem leitor, descarta).
Linha: `<timestamp_ms> <down|move|up|cancel> <id> <x> <y> <pressure>`; `frame` fecha cada pacote.
timestamp = uptime do Android; x,y em pixels do buffer.
Multi-touch: sim. Todos os ponteiros do MotionEvent sao enviados com ids estaveis (POINTER_DOWN/UP).
No wl_touch os ids vao de 0 a 255; o maximo de dedos e o da tela.
Um leitor por vez. Ferramentas: tx-touch-log, ~/.local/share/tx-home/example.sh (3 dedos = workspace).
Os gestos nao sao consumidos: os programas tambem recebem o toque.
