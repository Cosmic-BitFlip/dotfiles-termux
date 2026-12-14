/*
 * Fake tx-home host for the txwl.sock protocol (testes headless).
 *
 * - valida BUFFER/FRAME e imprime fps
 * - tira screenshot sob demanda: crie o arquivo "$TXWL_SHOT_DIR/shot.req";
 *   o proximo FRAME vira "$TXWL_SHOT_DIR/shot-N.ppm" e o pedido e apagado
 * - injeta toque: escreva "tap X Y" (ou "down X Y"/"move X Y"/"up X Y")
 *   em "$TXWL_SHOT_DIR/touch"
 *
 * variaveis: TXWL_SOCK (socket), TXWL_SHOT_DIR (pasta dos controles)
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

#define MAGIC 0x31575854u
typedef struct { uint32_t magic, type, a, b; } Msg;
typedef struct { uint32_t width, height, layers, format; uint64_t usage; uint32_t stride, rfu0; uint64_t rfu1; } Desc;

static int C, W, H;
static const char *shotdir = ".";
static void *ahbs[8] = {0};
static unsigned long shots = 0;
static unsigned last_slot = 0;
static int touch_id = 7;

static void msleep(int ms) { struct timespec t = {ms / 1000, (long)(ms % 1000) * 1000000L}; nanosleep(&t, 0); }
static int snd(uint32_t type, uint32_t a, uint32_t b) {
    Msg m = {MAGIC, type, a, b};
    return send(C, &m, sizeof m, MSG_NOSIGNAL) == (ssize_t)sizeof m ? 0 : -1;
}
static int snd_touch(uint32_t action, int x, int y) {
    if (x < 0) x = 0; if (x >= W) x = W - 1;
    if (y < 0) y = 0; if (y >= H) y = H - 1;
    return snd(3, action | ((uint32_t)touch_id << 8), (uint32_t)x | ((uint32_t)y << 16));
}

static int exists(const char *dir, const char *name, char *out, size_t n) {
    snprintf(out, n, "%s/%s", dir, name);
    return access(out, F_OK) == 0;
}

/* le comandos de toque do arquivo de controle; apaga depois */
static void poll_touch(void) {
    char p[512];
    if (!exists(shotdir, "touch", p, sizeof p)) return;
    FILE *f = fopen(p, "r");
    if (!f) { unlink(p); return; }
    char line[256];
    while (fgets(line, sizeof line, f)) {
        char cmd[16]; int x, y;
        if (sscanf(line, "%15s %d %d", cmd, &x, &y) != 3) continue;
        if (!strcmp(cmd, "tap")) { snd_touch(0, x, y); msleep(40); snd_touch(1, x, y); }
        else if (!strcmp(cmd, "down")) snd_touch(0, x, y);
        else if (!strcmp(cmd, "move")) snd_touch(2, x, y);
        else if (!strcmp(cmd, "up"))   snd_touch(1, x, y);
        printf("HOST: touch %s %d %d\n", cmd, x, y);
    }
    fclose(f);
    unlink(p);
}

/* despeja o buffer do ultimo frame em PPM (RGB) quando pedido */
static void maybe_shot(int (*lock)(void *, uint64_t, int32_t, void *, void **),
                       int (*unlock)(void *, int32_t *),
                       void (*desc)(void *, Desc *), unsigned slot) {
    char p[512];
    if (!exists(shotdir, "shot.req", p, sizeof p)) return;
    if (!lock || !unlock || slot >= 8 || !ahbs[slot]) return;
    Desc d; desc(ahbs[slot], &d);
    unsigned char *src = 0;
    if (lock(ahbs[slot], 0x3, -1, 0, (void **)&src) != 0 || !src) { printf("HOST: shot lock failed\n"); return; }
    char out[560]; snprintf(out, sizeof out, "%s/shot-%lu.ppm", shotdir, ++shots);
    char tmp[600]; snprintf(tmp, sizeof tmp, "%s.tmp", out);
    FILE *f = fopen(tmp, "wb");
    if (f) {
        fprintf(f, "P6\n%u %u\n255\n", d.width, d.height);
        /* d.stride e em PIXELS; fmt 5 = B8G8R8A8 -> PPM quer R,G,B */
        for (uint32_t y = 0; y < d.height; y++) {
            unsigned char *row = src + (size_t)y * d.stride * 4;
            for (uint32_t x = 0; x < d.width; x++) {
                unsigned char *px = row + (size_t)x * 4;
                fputc(px[2], f); fputc(px[1], f); fputc(px[0], f);
            }
        }
        fclose(f);
        rename(tmp, out);
        printf("HOST: shot %s %ux%u\n", out, d.width, d.height);
    } else unlink(tmp);
    unlock(ahbs[slot], 0);
    unlink(p);
}

int main(int argc, char **argv) {
    setvbuf(stdout, 0, _IONBF, 0);
    W = argc > 1 ? atoi(argv[1]) : 720;
    H = argc > 2 ? atoi(argv[2]) : 1600;
    const char *sd = getenv("TXWL_SHOT_DIR");
    if (sd) shotdir = sd;

    void *nw = dlopen("/system/lib64/libnativewindow.so", RTLD_NOW);
    int (*rcv)(int, void **) = dlsym(nw, "AHardwareBuffer_recvHandleFromUnixSocket");
    void (*desc)(void *, Desc *) = dlsym(nw, "AHardwareBuffer_describe");
    void (*rel)(void *) = dlsym(nw, "AHardwareBuffer_release");
    int (*lock)(void *, uint64_t, int32_t, void *, void **) = dlsym(nw, "AHardwareBuffer_lock");
    int (*unlock)(void *, int32_t *) = dlsym(nw, "AHardwareBuffer_unlock");
    if (!nw || !rcv || !desc || !rel) { printf("HOST: AHB api missing\n"); return 1; }

    const char *path = getenv("TXWL_SOCK");
    char buf[256];
    if (!path) { const char *t = getenv("TMPDIR"); snprintf(buf, sizeof buf, "%s/txwl.sock", t ? t : "/data/data/com.termux/files/usr/tmp"); path = buf; }
    int s = socket(AF_UNIX, SOCK_STREAM, 0);
    struct sockaddr_un sa = {.sun_family = AF_UNIX};
    strncpy(sa.sun_path, path, sizeof sa.sun_path - 1);
    unlink(path);
    if (bind(s, (void *)&sa, sizeof sa) < 0) { perror("HOST bind"); return 1; }
    listen(s, 1);
    printf("HOST: listening %s %dx%d\n", path, W, H);
    C = accept(s, 0, 0);
    struct timeval tv = {0, 200000}; /* 200ms: da tempo de checar os controles */
    setsockopt(C, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    printf("HOST: compositor connected\n");
    if (snd(0, (uint32_t)W, (uint32_t)H)) { printf("HOST: hello failed\n"); return 1; }

    unsigned long frames = 0, bufs = 0;
    int sampled = 0;
    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (;;) {
        poll_touch();
        Msg m;
        ssize_t n = recv(C, &m, sizeof m, MSG_WAITALL);
        if (n < 0 && (errno == EAGAIN || errno == EWOULDBLOCK)) { maybe_shot(lock, unlock, desc, last_slot); continue; }
        if (n != (ssize_t)sizeof m) { printf("HOST: closed (n=%zd errno=%d)\n", n, errno); break; }
        if (m.magic != MAGIC) { printf("HOST: bad magic %08x\n", m.magic); break; }
        if (m.type == 1) {
            void *ab = 0;
            int r = rcv(C, &ab);
            if (r != 0 || !ab) { printf("HOST: handle recv failed\n"); break; }
            if (m.a < 8) { if (ahbs[m.a]) rel(ahbs[m.a]); ahbs[m.a] = ab; }
            Desc d; desc(ab, &d);
            bufs++;
            printf("HOST: BUFFER slot=%u %ux%u fmt=%u usage=%llx stride=%u\n", m.a, d.width, d.height, d.format,
                   (unsigned long long)d.usage, d.stride);
        } else if (m.type == 2) {
            frames++; last_slot = m.a;
            if (!sampled && lock && unlock && m.a < 8 && ahbs[m.a]) {
                Desc d; desc(ahbs[m.a], &d);
                unsigned char *p = 0;
                if (lock(ahbs[m.a], 0x3, -1, 0, (void **)&p) == 0 && p) {
                    printf("HOST: pixel TL=%u,%u,%u,%u  center=%u,%u,%u,%u\n", p[0], p[1], p[2], p[3],
                           p[((d.height / 2) * d.stride + d.width / 2) * 4 + 0],
                           p[((d.height / 2) * d.stride + d.width / 2) * 4 + 1],
                           p[((d.height / 2) * d.stride + d.width / 2) * 4 + 2],
                           p[((d.height / 2) * d.stride + d.width / 2) * 4 + 3]);
                    unlock(ahbs[m.a], 0);
                    sampled = 1;
                } else printf("HOST: lock failed\n");
            }
            maybe_shot(lock, unlock, desc, m.a);
            if (frames % 30 == 0) {
                clock_gettime(CLOCK_MONOTONIC, &t1);
                double dt = (t1.tv_sec - t0.tv_sec) + (t1.tv_nsec - t0.tv_nsec) / 1e9;
                printf("HOST: %lu frames, %.1f fps\n", frames, frames / dt);
            }
        } else {
            printf("HOST: msg type=%u a=%u b=%u\n", m.type, m.a, m.b);
        }
    }
    (void)bufs;
    return 0;
}
