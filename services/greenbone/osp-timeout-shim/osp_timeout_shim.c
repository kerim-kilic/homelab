/*
 * Raise gvmd's OSP connection timeout, which gvm-libs hard-codes to 32 seconds.
 *
 * Why: since gvm-libs 23.16 (gvmd 26.44+ images), gvmd gives up on the scanner socket
 * after 32 s. Sending the full VT list (~196,000 tests) takes minutes, so the VT sync
 * fails every time, gvmd retries every ~45 s, and ospd-openvas piles up abandoned
 * requests until it is OOM-killed. Upstream: https://github.com/greenbone/gvmd/issues/3253
 *
 * How: loaded into gvmd with LD_PRELOAD (see ../compose.override.yaml). At startup it
 * calls gvm-libs' own osp_set_connection_timeout(), which gvmd itself never calls.
 * gvmd reads the value for every new scanner connection, so once is enough.
 *
 * LD_PRELOAD loads this into every process in the container (sh, psql, ...). Those
 * don't have libgvm_osp, so dlsym finds nothing and the shim does nothing.
 *
 * Remove once gvmd makes the timeout configurable (proposed: GVMD_OSP_CONNECTION_TIMEOUT).
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#define DEFAULT_SECONDS 600

__attribute__((constructor)) static void osp_timeout_shim_init(void)
{
    void (*set_timeout)(time_t) =
        (void (*)(time_t))dlsym(RTLD_DEFAULT, "osp_set_connection_timeout");
    if (!set_timeout)
        return;

    long seconds = DEFAULT_SECONDS;
    const char *env = getenv("OSP_TIMEOUT_SHIM_SECONDS");
    if (env) {
        char *end;
        long value = strtol(env, &end, 10);
        if (*env && !*end && value > 0)
            seconds = value;
    }

    set_timeout((time_t)seconds);
    fprintf(stderr, "osp_timeout_shim: OSP connection timeout set to %ld s\n", seconds);
}
