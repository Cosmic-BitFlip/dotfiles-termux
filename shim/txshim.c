/* libtxshim: LD_PRELOAD no mango. O backend txwl (sem fonte) so cria ponteiro e teclado;
 * aqui interceptamos as mensagens do app para dar wl_touch real, scroll e teclas evdev.
 * O toque usa o proprio mango para o hit-test: a mensagem vira "mover ponteiro" e a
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
static unsigned stamp;
static struct { int on; double ox, oy; } pt[256];
static struct { int pending, id; double x, y; unsigned stamp; } down;
static int dbg;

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

void wlr_seat_pointer_notify_enter(void *s, void *surface, double sx, double sy) {
    void (*f)(void *, void *, double, double) = sym("wlr_seat_pointer_notify_enter");
    foc = surface; fsx = sx; fsy = sy; stamp++;
    f(s, surface, sx, sy);
}

void wlr_seat_pointer_notify_motion(void *s, uint32_t t, double sx, double sy) {
    void (*f)(void *, uint32_t, double, double) = sym("wlr_seat_pointer_notify_motion");
    fsx = sx; fsy = sy; stamp++;
    f(s, t, sx, sy);
}

void wlr_seat_pointer_notify_clear_focus(void *s) {
    void (*f)(void *) = sym("wlr_seat_pointer_notify_clear_focus");
    foc = NULL; stamp++;
    f(s);
}

/* ---- toque ---- */

static void frame(void) {
    void (*f)(void *) = sym("wlr_seat_touch_notify_frame");
    f(seat);
}

/* roda depois que o mango processou o movimento */
static void flush_down(void) {
    if (!down.pending) return;
    down.pending = 0;
    static int miss;
    if (down.stamp == stamp) {
        /* o backend ignorou o "mover": avisa o app para voltar ao modo ponteiro */
        fprintf(stderr, "txshim: o backend nao moveu o ponteiro antes do down\n");
        if (++miss == 3) flag("direct.fail");
        return;
    }
    miss = 0;
    if (!foc) { LOG("down sem superficie"); return; }
    uint32_t (*f)(void *, void *, uint32_t, int32_t, double, double) = sym("wlr_seat_touch_notify_down");
    f(seat, foc, now(), down.id, fsx, fsy);
    frame();
    pt[down.id].on = 1;
    pt[down.id].ox = down.x - fsx;
    pt[down.id].oy = down.y - fsy;
    LOG("down id=%d %.0f,%.0f", down.id, fsx, fsy);
}

static void idle(void *d) { (void)d; flush_down(); }

/* devolve 1 se a mensagem deve ser trocada por uma inofensiva */
static int handle(Msg *m) {
    if (!seat) return 0;
    if (m->type == 3 && (m->a & 0x80000000u)) {
        int action = m->a & 0xff, id = (m->a >> 8) & 0xff;
        double x = m->b & 0xffff, y = m->b >> 16;
        if (action == 0) {
            down.pending = 1;
            down.id = id;
            down.x = x;
            down.y = y;
            down.stamp = stamp;
            void *(*loop)(void *) = sym("wl_display_get_event_loop");
            void *(*add)(void *, void (*)(void *), void *) = sym("wl_event_loop_add_idle");
            add(loop(display), idle, NULL);
            m->a = 2 | (id << 8); /* segue como "mover ponteiro" */
            return 0;
        }
        if (pt[id].on) {
            if (action == 2) {
                void (*f)(void *, uint32_t, int32_t, double, double) = sym("wlr_seat_touch_notify_motion");
                f(seat, now(), id, x - pt[id].ox, y - pt[id].oy);
            } else {
                uint32_t (*f)(void *, uint32_t, int32_t) = sym("wlr_seat_touch_notify_up");
                f(seat, now(), id);
                pt[id].on = 0;
            }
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
        } else if (kbd) {
            void (*f)(void *, struct key_event *) = sym("wlr_keyboard_notify_key");
            struct key_event ev = {now(), code, true, pressed};
            f(kbd, &ev);
        }
        LOG("tecla/botao %u %d", code, pressed);
        return 1;
    }
    if (m->type == 5) {
        int16_t dx = (int16_t)(m->a & 0xffff), dy = (int16_t)(m->a >> 16);
        void (*f)(void *, uint32_t, int, double, int32_t, int, int) = sym("wlr_seat_pointer_notify_axis");
        void (*pf)(void *) = sym("wlr_seat_pointer_notify_frame");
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
    if (len == sizeof(Msg)) flush_down();
    ssize_t n = real(fd, buf, len, flags);
    Msg *m = buf;
    if (n == (ssize_t)sizeof(Msg) && len == sizeof(Msg) && m->magic == MAGIC && handle(m)) {
        m->type = 4; /* tecla 0 (desconhecida), solta: o backend ignora */
        m->a = 0;
        m->b = 0;
    }
    return n;
}
