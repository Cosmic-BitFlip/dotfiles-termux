// tx-home: ajustes para tela de toque (Wayland/Termux).
// Este bloco e aplicado pelo "tx-firefox" no user.js de cada perfil.
// Feche e abra o Firefox depois de aplicar.

// eventos de toque (o prefs.js do pacote ja liga, mas garantimos aqui)
user_pref("dom.w3c_touch_events.enabled", 1);

// o dispositivo e dedo: pointer: coarse e sem hover nas paginas
user_pref("ui.primaryPointerCapabilities", 1); // 1 = coarse, 2 = fine, 4 = hover
user_pref("ui.allPointerCapabilities", 1);     // sem mouse/penas

// toque longo = menu de contexto (em vez de selecionar texto)
user_pref("ui.click_hold_context_menus", true);
user_pref("ui.click_hold_context_menus.delay", 500);

// pinch para zoom (no desktop o APZ vem desligado por padrao)
user_pref("apz.allow_zooming", true);
user_pref("general.smoothScroll", true);
user_pref("apz.gtk.kinetic_scroll.enabled", true);
user_pref("apz.gtk.touchpad_pinch.enabled", true);
user_pref("apz.allow_double_tap_zooming", true);
user_pref("browser.gesture.pinch.in", "cmd_fullZoomReduce");
user_pref("browser.gesture.pinch.out", "cmd_fullZoomEnlarge");

// barras de rolagem finas, mais faceis de arrastar com o dedo
user_pref("ui.useOverlayScrollbars", 1);
