/* memhog.c — bounded anonymous-memory pressure generator for the S30 fault
 * reproducer soak (see scripts/s30-soak-repro.sh).
 *
 * Allocates exactly <size_mb> MiB once, then walks the mapping in a slow cycle,
 * touching one page per step so the pages stay resident and account for real
 * RSS while never doing enough work to starve the CPU. It never allocates more
 * than requested — the caller's systemd scope MemoryMax is the hard ceiling.
 *
 * SIGTERM/SIGINT: release and exit 0, so the orchestrator can tear the
 * pressure arm down cleanly without leaking an anonymous mapping.
 *
 * Build: cc -O2 -o memhog memhog.c
 * Usage: memhog <size_mb> [touch_interval_us]
 *
 * SPDX-License-Identifier: MIT
 */
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

static volatile sig_atomic_t g_stop = 0;

static void on_signal(int sig)
{
    (void)sig;
    g_stop = 1;
}

static long page_size_cached(void)
{
    static long ps;
    if (!ps)
        ps = sysconf(_SC_PAGESIZE);
    return ps;
}

/* monotonic sleep that wakes early on stop */
static void sleep_until_ms(int ms)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    long target_ns = ts.tv_sec * 1000000000L + ts.tv_nsec + (long)ms * 1000000L;
    while (!g_stop) {
        struct timespec now;
        clock_gettime(CLOCK_MONOTONIC, &now);
        long now_ns = now.tv_sec * 1000000000L + now.tv_nsec;
        if (now_ns >= target_ns)
            break;
        struct timespec req;
        long delta = target_ns - now_ns;
        req.tv_sec = delta / 1000000000L;
        req.tv_nsec = delta % 1000000000L;
        nanosleep(&req, NULL);
    }
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "usage: memhog <size_mb> [touch_interval_us=%d]\n", 2000);
        return 2;
    }
    long size_mb = strtol(argv[1], NULL, 10);
    int interval_us = argc > 2 ? atoi(argv[2]) : 2000;
    if (size_mb <= 0 || size_mb > 65536) {
        fprintf(stderr, "memhog: size out of range: %ld\n", size_mb);
        return 2;
    }

    size_t total = (size_t)size_mb << 20;
    long ps = page_size_cached();
    unsigned char *p = mmap(NULL, total, PROT_READ | PROT_WRITE,
                            MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) {
        fprintf(stderr, "memhog: mmap %zu bytes failed: %s\n", total, strerror(errno));
        return 1;
    }

    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = on_signal;
    sigaction(SIGTERM, &sa, NULL);
    sigaction(SIGINT, &sa, NULL);

    /* first pass: fault every page in so RSS == requested immediately */
    for (size_t off = 0; off < total && !g_stop; off += (size_t)ps)
        p[off] = (unsigned char)(off ^ 0x5a);

    fprintf(stdout, "memhog: %ld MiB resident pid=%d\n", size_mb, getpid());
    fflush(stdout);

    /* steady state: one page per interval, cycling — keeps the RSS warm without
     * burning CPU; each page is rewritten with a fresh byte so the access is
     * real (write fault already done, but keeps pages in the workingset). */
    size_t off = 0;
    while (!g_stop) {
        p[off] = (unsigned char)(off + (unsigned)time(NULL));
        off += (size_t)ps;
        if (off >= total)
            off = 0;
        usleep((useconds_t)interval_us);
    }

    munmap(p, total);
    fprintf(stdout, "memhog: released, exiting\n");
    return 0;
}
