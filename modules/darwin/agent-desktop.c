// ~/.local/bin/agent-desktop on a Mac. The binary is checked in because Accessibility and
// Screen Recording are granted to its ad-hoc cdhash and clang's output is not reproducible:
// rebuilding means granting both again on every Mac. Build with:
//   clang -Os -o modules/darwin/home/.local/bin/agent-desktop modules/darwin/agent-desktop.c \
//     -framework ApplicationServices -framework CoreGraphics
//
// macOS charges TCC to the responsible process. Started from a T3 agent that is the ad-hoc
// signed t3 server, which loses its grants on every update, and granting agent-desktop's own
// binary only lasts until its store path changes. So this launcher re-spawns itself with
// responsibility disclaimed and runs agent-desktop as its child: the grants belong to this file,
// whose path and bytes never change. It runs only the store's agent-desktop, so the grant
// does not reach anything else.
#include <ApplicationServices/ApplicationServices.h>
#include <errno.h>
#include <libgen.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;
int responsibility_spawnattrs_setdisclaim(posix_spawnattr_t *attrs, int disclaim);

#define STAGE "AGENT_DESKTOP_HOST"
#define STORE_BIN "/opt/fspec/current/bin/agent-desktop"

static pid_t child;

static void forward(int sig) {
    if (child > 0) kill(child, sig);
}

static int run(const char *path, char **argv, int disclaim) {
    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);
    if (disclaim) responsibility_spawnattrs_setdisclaim(&attr, 1);
    int rc = posix_spawn(&child, path, NULL, &attr, argv, environ);
    posix_spawnattr_destroy(&attr);
    if (rc) {
        fprintf(stderr, "agent-desktop: cannot run %s: %s\n", path, strerror(rc));
        return 127;
    }
    int sigs[] = {SIGINT, SIGTERM, SIGHUP, SIGQUIT};
    for (size_t i = 0; i < sizeof sigs / sizeof *sigs; i++) signal(sigs[i], forward);
    int status;
    while (waitpid(child, &status, 0) < 0)
        if (errno != EINTR) return 127;
    return WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
}

int main(int argc, char **argv) {
    (void)argc;
    if (!getenv(STAGE)) {
        char self[PATH_MAX];
        uint32_t size = sizeof self;
        if (_NSGetExecutablePath(self, &size) != 0) return 127;
        setenv(STAGE, "1", 1);
        return run(self, argv, 1);
    }
    unsetenv(STAGE);

    char real[PATH_MAX], native[PATH_MAX], helper[PATH_MAX];
    if (!realpath(STORE_BIN, real)) {
        fprintf(stderr, "agent-desktop: %s: %s\n", STORE_BIN, strerror(errno));
        return 127;
    }
    char *dir = dirname(real);
    snprintf(native, sizeof native, "%s/agent-desktop-darwin-arm64", dir);
    snprintf(helper, sizeof helper, "%s/agent-desktop-macos-helper-darwin-arm64", dir);
    setenv("AGENT_DESKTOP_MACOS_HELPER_PATH", helper, 0);

    // `agent-desktop permissions` lists this launcher under Accessibility and Screen Recording,
    // so a new Mac needs two toggles instead of a file picker.
    if (argv[1] && strcmp(argv[1], "permissions") == 0) {
        const void *keys[] = {kAXTrustedCheckOptionPrompt};
        const void *vals[] = {kCFBooleanTrue};
        CFDictionaryRef opts = CFDictionaryCreate(NULL, keys, vals, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        AXIsProcessTrustedWithOptions(opts);
        CFRelease(opts);
        if (!CGPreflightScreenCaptureAccess()) CGRequestScreenCaptureAccess();
    }

    argv[0] = native;
    return run(native, argv, 0);
}
