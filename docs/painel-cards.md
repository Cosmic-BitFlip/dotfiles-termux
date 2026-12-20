# Painel em cards (Configurações > Painel)

Duas formas de painel, trocáveis ao vivo em **Configurações > Painel > layout do painel**:

- **páginas deslizantes** (o de sempre). A página 0 ganhou o botão de Bluetooth ao lado do Wi-Fi.
- **cards com abas**: um painel só, com barra lateral (Início, Rede, Mídia, Sistema, Clima, Notificações, Agenda, Janelas, Ajustes).

## Rádios (Wi-Fi, Bluetooth, dados, modo avião)

    tx-ctl radios                    # JSON: 1 ligado, 0 desligado, -1 sem root (não dá para ler)
    tx-ctl radio bt [on|off|toggle]  # wifi | bt | aviao | dados

Com root usa `svc` / `cmd connectivity` via `tx-su`; sem root abre o painel do Android.

## Abrir uma aba pelo terminal ou gesto

    quickshell ipc -c tx call panel aba rede     # inicio | rede | midia | sistema | clima | notif | agenda | janela | ajustes

## Ajustes novos

Painel: layout, lado e aparência das abas, aba ao abrir, cards por linha, altura, espaço, opacidade, cantos e borda dos cards,
ordem/visibilidade das abas e dos botões do Início. Toque e texto: vibração ao tocar (usa `tx-ctl vibrar`), negrito.
Barra: data junto do relógio e item "Wi-Fi e Bluetooth" (vem desligado). Notificações: largura, cantos e opacidade dos cartões.

## Cidade do clima

Fica em `~/.config/tx/cidade` (só no aparelho, fora do repositório). Configurações > Clima e local: campo de texto, botão do GPS
(Termux:API) e "descobrir pelo IP". Pelo terminal: `tx-ctl cidade Curitiba` | `tx-ctl cidade gps` | `tx-ctl cidade ip` | `tx-ctl cidade` (mostra).
