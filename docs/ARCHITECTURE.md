# tx-home Wayland: arquitetura
- App (WaylandActivity) e o servidor em $PREFIX/tmp/txwl.sock; o mango e o cliente e manda AHardwareBuffers.
- O backend txwl vem compilado no binario prebuilt/mango (fonte fora deste repo) e so cria ponteiro e teclado.
- shim/txshim.c (LD_PRELOAD no mango) adiciona wl_touch, scroll, botao direito e teclas evdev (volume).
  Desligar: touch ~/.config/tx/noshim && tx-wayland --restart
- Protocolo extra: TOUCH com bit31 = toque nativo; KEY com bit31 = codigo evdev/botao; tipo 5 = scroll.

## Limitacao aceita
O teclado virtual (wvkbd/svkbd ou o do Android) nao redimensiona as janelas no Wayland.
