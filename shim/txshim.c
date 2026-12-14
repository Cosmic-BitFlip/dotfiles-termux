/* libtxshim: LD_PRELOAD no mango. O backend txwl (sem fonte) so cria ponteiro e teclado;
 * aqui interceptamos as mensagens do app para dar wl_touch real, scroll e teclas evdev.
 * O toque usa o proprio mango para o hit-test: o shim move o ponteiro e a
 * superficie focada (com coords locais) recebe o wl_touch. Log: TX_DEBUG=1. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>

#define MAGIC 0x31575854u
typedef struct { uint32_t magic, type, a, b; } Msg;
struct key_event { uint32_t time_msec, keycode; bool update_state; int state; };


static void *sym(const char *n) {
    void *p = dlsym(RTLD_NEXT, n);
    return p ? p : dlsym(RTLD_DEFAULT, n);
}

static void *seat, *display, *kbd;
static void *foc;                 /* superficie sob o ponteiro */
static double fsx, fsy;
static struct { int on; double ox, oy; } pt[256];
static int dbg;
static char *ptr;            /* struct wlr_pointer do backend txwl */
static double bw, bh;        /* tamanho do buffer (vem do HELLO do app) */
static int bdown = -1;       /* dedo que o backend considera apertado */

#define LOG(...) do { if (dbg) { fprintf(stderr, "txshim: " __VA_ARGS__); fputc('\n', stderr); } } while (0)

static uint32_t now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint32_t)(t.tv_sec * 1000 + t.tv_nsec / 1000000);
}

__attribute__((constructor)) static void init(void) {
    dbg = getenv("TX_DEBUG") != NULL;
    unsetenv("LD_PRELOAD"); /* os programas abertos pelo mango nao herdam o shim */
}

static void flag(const char *name) {
    const char *p = getenv("PREFIX");
    char path[256];
    snprintf(path, sizeof path, "%s/var/run/tx-home/%s", p ? p : "/data/data/com.termux/files/usr", name);
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0600);
    if (fd >= 0) close(fd);
}

/* ---- ganchos ---- */

void *wlr_seat_create(void *dpy, const char *name) {
    void *(*f)(void *, const char *) = sym("wlr_seat_create");
    void *s = f(dpy, name);
    seat = s;
    display = dpy;
    flag("shim.ok");
    fprintf(stderr, "txshim: ativo\n");
    return s;
}

void wlr_seat_set_capabilities(void *s, uint32_t caps) {
    void (*f)(void *, uint32_t) = sym("wlr_seat_set_capabilities");
    f(s, caps | 4 /* WL_SEAT_CAPABILITY_TOUCH */);
}

void wlr_keyboard_init(void *k, const void *impl, const char *name) {
    void (*f)(void *, const void *, const char *) = sym("wlr_keyboard_init");
    f(k, impl, name);
    if (!kbd || (name && !strcmp(name, "txwl-keyboard"))) kbd = k;
}

void wlr_pointer_init(void *p, const void *impl, const char *name) {
    void (*f)(void *, const void *, const char *) = sym("wlr_pointer_init");
    f(p, impl, name);
    if (!ptr || (name && !strcmp(name, "txwl-pointer"))) ptr = p;
}

/* ---- cursor ----
 * Clientes (Qt, foot...) definem o cursor por superficie, em tamanho proprio (gigante por um
 * instante) ou o escondem (cursor some fora do painel do quickshell). Aqui o cursor do
 * compositor e SEMPRE o xcursor do tema (left_ptr), no tamanho de cursor_size.
 * Desligar: TX_COMPOSITOR_CURSOR=1 (comportamento normal). */
/* O cursor e desenhado por software no frame do compositor; sem dano na saida o frame nao
 * e refeito e a seta so aparece onde algo anima (painel). Pedimos um frame a cada mudanca. */
static void *out_main, *cur_mgr;
void wlr_output_init(void *o, void *backend, const void *impl, void *loop, const void *state) {
    void (*f)(void *, void *, const void *, void *, const void *) = sym("wlr_output_init");
    f(o, backend, impl, loop, state);
    if (!out_main) out_main = o;
}
static void *scene_out;
void *wlr_scene_output_create(void *scene, void *output) {
    void *(*f)(void *, void *) = sym("wlr_scene_output_create");
    void *r = f(scene, output);
    if (!scene_out) scene_out = r;
    return r;
}
static void kick(void) {
    void (*f)(void *) = sym("wlr_output_schedule_frame");
    void (*sp)(void *, int, int) = sym("wlr_scene_output_set_position");
    static int n; static struct timespec last;
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    long ms = (t.tv_sec - last.tv_sec) * 1000 + (t.tv_nsec - last.tv_nsec) / 1000000;
    if (dbg && (n++ % 40) == 0) fprintf(stderr, "txshim: kick #%d out=%p scene=%p mgr=%p\n", n, out_main, scene_out, cur_mgr);
    /* o mango so repinta a regiao com dano e o dano do cursor por software nao chega;
     * mover a saida 1px e voltar danifica a saida inteira (limitado a ~60/s) */
    if (sp && scene_out && ms >= 16 && getenv("TX_NO_DAMAGE") == NULL) {
        last = t; sp(scene_out, 1, 0); sp(scene_out, 0, 0);
    }
    if (f && out_main) f(out_main);
}
static int cur_in;
static int cur_fixed(void *cur) {
    void (*f)(void *, void *, const char *) = sym("wlr_cursor_set_xcursor");
    if (getenv("TX_COMPOSITOR_CURSOR") || cur_in || !cur_mgr || !cur || !f) return 0;
    cur_in = 1; f(cur, cur_mgr, "left_ptr"); cur_in = 0;
    kick();
    return 1;
}
void wlr_cursor_set_xcursor(void *cur, void *mgr, const char *name) {
    void (*f)(void *, void *, const char *) = sym("wlr_cursor_set_xcursor");
    if (mgr) cur_mgr = mgr;
    if (!cur_in && !getenv("TX_COMPOSITOR_CURSOR")) name = "left_ptr";
    int was = cur_in; cur_in = 1; f(cur, mgr, name); cur_in = was;
}
void wlr_cursor_set_surface(void *cur, void *surf, int32_t hx, int32_t hy) {
    void (*f)(void *, void *, int32_t, int32_t) = sym("wlr_cursor_set_surface");
    if (cur_fixed(cur)) return;
    f(cur, surf, hx, hy);
}
void wlr_cursor_set_buffer(void *cur, void *buf, int32_t hx, int32_t hy, float scale) {
    void (*f)(void *, void *, int32_t, int32_t, float) = sym("wlr_cursor_set_buffer");
    if (cur_fixed(cur)) return;
    f(cur, buf, hx, hy, scale);
}
void wlr_cursor_unset_image(void *cur) {
    void (*f)(void *) = sym("wlr_cursor_unset_image");
    if (cur_fixed(cur)) return;
    f(cur);
}

void wlr_seat_pointer_notify_enter(void *s, void *surface, double sx, double sy) {
    void (*f)(void *, void *, double, double) = sym("wlr_seat_pointer_notify_enter");
    foc = surface; fsx = sx; fsy = sy;
    f(s, surface, sx, sy);
}

void wlr_seat_pointer_notify_motion(void *s, uint32_t t, double sx, double sy) {
    void (*f)(void *, uint32_t, double, double) = sym("wlr_seat_pointer_notify_motion");
    fsx = sx; fsy = sy;
    f(s, t, sx, sy);
}

void wlr_seat_pointer_notify_clear_focus(void *s) {
    void (*f)(void *) = sym("wlr_seat_pointer_notify_clear_focus");
    foc = NULL;
    f(s);
}

/* ---- toque ---- */

static void frame(void) {
    void (*f)(void *) = sym("wlr_seat_touch_notify_frame");
    f(seat);
}

/* O backend txwl ignora "mover" sem um "down" antes. Aqui movemos o cursor emitindo os
 * mesmos sinais que ele emite (offsets de struct wlr_pointer no wlroots 0.20). O mango
 * processa na hora, entao foc/fsx/fsy ja estao certos quando a funcao volta. */
static int move_to(double x, double y) {
    if (!ptr || bw <= 0 || bh <= 0) return 0;
    void (*emit)(void *, void *) = sym("wl_signal_emit_mutable");
    struct { void *pointer; uint32_t time_msec; double x, y; } ev = {ptr, now(), x / bw, y / bh};
    emit(ptr + 144, &ev);  /* events.motion_absolute */
    emit(ptr + 192, ptr);  /* events.frame */
    kick();
    return 1;
}

static void touch_up(int id) {
    uint32_t (*f)(void *, uint32_t, int32_t) = sym("wlr_seat_touch_notify_up");
    f(seat, now(), id);
    pt[id].on = 0;
}

static void key(uint32_t code, int pressed) {
    void (*f)(void *, struct key_event *) = sym("wlr_keyboard_notify_key");
    struct key_event ev = {now(), code, true, pressed};
    f(kbd, &ev);
}

/* devolve 1 se a mensagem deve ser trocada por uma inofensiva */
static int handle(Msg *m) {
    if (m->type == 0) { bw = m->a; bh = m->b; bdown = -1; return 0; }
    if (!seat) return 0;
    if (m->type == 3) {
        int action = m->a & 0xff, id = (m->a >> 8) & 0xff;
        double x = m->b & 0xffff, y = m->b >> 16;
        if (!(m->a & 0x80000000u)) { /* modos de ponteiro */
            int rid = m->a >> 8;
            if (action == 0) { if (bdown < 0) bdown = rid; return 0; }
            if (rid == bdown) { if (action == 1) bdown = -1; return 0; }
            if (action == 2) return move_to(x, y);
            return 0;
        }
        if (action == 0) {
            if (pt[id].on) { touch_up(id); frame(); }
            if (!move_to(x, y)) {
                fprintf(stderr, "txshim: ponteiro do backend nao capturado\n");
                flag("direct.fail");
                return 1;
            }
            if (!foc) { LOG("down sem superficie"); return 1; }
            uint32_t (*f)(void *, void *, uint32_t, int32_t, double, double) = sym("wlr_seat_touch_notify_down");
            f(seat, foc, now(), id, fsx, fsy);
            pt[id].on = 1;
            pt[id].ox = x - fsx;
            pt[id].oy = y - fsy;
            frame();
            LOG("down id=%d %.0f,%.0f", id, fsx, fsy);
        } else if (pt[id].on) {
            if (action == 2) {
                void (*f)(void *, uint32_t, int32_t, double, double) = sym("wlr_seat_touch_notify_motion");
                f(seat, now(), id, x - pt[id].ox, y - pt[id].oy);
            } else touch_up(id);
            frame();
        }
        return 1;
    }
    if (m->type == 4 && (m->a & 0x80000000u)) {
        uint32_t code = m->a & 0xffff;
        int pressed = (m->a >> 16) & 1;
        if (code >= 0x110) {
            uint32_t (*f)(void *, uint32_t, uint32_t, int) = sym("wlr_seat_pointer_notify_button");
            void (*pf)(void *) = sym("wlr_seat_pointer_notify_frame");
            f(seat, now(), code, pressed);
            pf(seat);
        } else if (kbd) key(code, pressed);
        LOG("tecla/botao %u %d", code, pressed);
        return 1;
    }
    if (m->type == 5) {
        int16_t dx = (int16_t)(m->a & 0xffff), dy = (int16_t)(m->a >> 16);
        void (*f)(void *, uint32_t, int, double, int32_t, int, int) = sym("wlr_seat_pointer_notify_axis");
        void (*pf)(void *) = sym("wlr_seat_pointer_notify_frame");
        if (m->b == 1) { /* pinch: um passo de Ctrl+roda por mensagem */
            if (!kbd || !dy) return 1;
            int dir = dy > 0 ? 1 : -1;
            key(29 /* KEY_LEFTCTRL */, 1);
            f(seat, now(), 0, dir * 15.0, dir * 120, 0, 0);
            pf(seat);
            key(29, 0);
            return 1;
        }
        /* source 1 = dedo; valor 0 = axis_stop */
        if (dy || !dx) f(seat, now(), 0, dy, 0, 1, 0);
        if (dx || !dy) f(seat, now(), 1, dx, 0, 1, 0);
        pf(seat);
        return 1;
    }
    return 0;
}

ssize_t recv(int fd, void *buf, size_t len, int flags) {
    static ssize_t (*real)(int, void *, size_t, int);
    if (!real) real = dlsym(RTLD_NEXT, "recv");
    ssize_t n = real(fd, buf, len, flags);
    Msg *m = buf;
    if (n == (ssize_t)sizeof(Msg) && len == sizeof(Msg) && m->magic == MAGIC && handle(m)) {
        m->type = 4; /* tecla 0 (desconhecida), solta: o backend ignora */
        m->a = 0;
        m->b = 0;
    }
    return n;
}
