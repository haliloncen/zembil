#include "cpty.h"

#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/resource.h>
#include <sys/ttydefaults.h>
#include <termios.h>
#include <unistd.h>
#include <util.h>

static void mt_default_termios(struct termios *t) {
    memset(t, 0, sizeof(*t));
    // The BSD defaults (sys/ttydefaults.h) plus IUTF8 so the line editor erases whole
    // UTF-8 characters (ğ, ş, ı ...) in canonical mode.
    t->c_iflag = TTYDEF_IFLAG | IUTF8;
    t->c_oflag = TTYDEF_OFLAG;
    t->c_cflag = TTYDEF_CFLAG;
    t->c_lflag = TTYDEF_LFLAG;
    t->c_cc[VEOF] = CEOF;
    t->c_cc[VEOL] = _POSIX_VDISABLE;
    t->c_cc[VEOL2] = _POSIX_VDISABLE;
    t->c_cc[VERASE] = 0x7F; // DEL, what terminals send for Backspace
    t->c_cc[VWERASE] = CWERASE;
    t->c_cc[VKILL] = CKILL;
    t->c_cc[VREPRINT] = CREPRINT;
    t->c_cc[VINTR] = CINTR;
    t->c_cc[VQUIT] = CQUIT;
    t->c_cc[VSUSP] = CSUSP;
    t->c_cc[VDSUSP] = CDSUSP;
    t->c_cc[VSTART] = CSTART;
    t->c_cc[VSTOP] = CSTOP;
    t->c_cc[VLNEXT] = CLNEXT;
    t->c_cc[VDISCARD] = CDISCARD;
    t->c_cc[VMIN] = CMIN;
    t->c_cc[VTIME] = CTIME;
    t->c_cc[VSTATUS] = CSTATUS;
    cfsetispeed(t, TTYDEF_SPEED);
    cfsetospeed(t, TTYDEF_SPEED);
}

pid_t mt_forkpty_exec(int *master_fd,
                      const char *path,
                      char *const argv[],
                      char *const envp[],
                      const char *cwd,
                      unsigned short cols,
                      unsigned short rows,
                      unsigned short width_px,
                      unsigned short height_px) {
    struct termios term;
    mt_default_termios(&term);
    struct winsize size = {.ws_row = rows, .ws_col = cols, .ws_xpixel = width_px, .ws_ypixel = height_px};

    // Highest descriptor to close in the child, computed before fork.
    struct rlimit limit;
    int max_fd = 4096;
    if (getrlimit(RLIMIT_NOFILE, &limit) == 0 && limit.rlim_cur != RLIM_INFINITY && limit.rlim_cur < 65536) {
        max_fd = (int)limit.rlim_cur;
    }

    // Block every signal across fork so the child never runs a parent handler.
    sigset_t all, previous;
    sigfillset(&all);
    pthread_sigmask(SIG_SETMASK, &all, &previous);

    pid_t pid = forkpty(master_fd, NULL, &term, &size);
    if (pid == 0) {
        // Child: async-signal-safe calls only.
        struct sigaction action;
        memset(&action, 0, sizeof(action));
        action.sa_handler = SIG_DFL;
        for (int sig = 1; sig < NSIG; sig++) {
            sigaction(sig, &action, NULL);
        }
        sigset_t empty;
        sigemptyset(&empty);
        sigprocmask(SIG_SETMASK, &empty, NULL);
        if (cwd != NULL) {
            (void)chdir(cwd);
        }
        for (int fd = 3; fd < max_fd; fd++) {
            close(fd);
        }
        execve(path, argv, envp);
        _exit(127);
    }

    int saved = errno;
    pthread_sigmask(SIG_SETMASK, &previous, NULL);
    if (pid > 0) {
        fcntl(*master_fd, F_SETFD, FD_CLOEXEC);
    }
    errno = saved;
    return pid;
}

int mt_pty_set_size(int master_fd,
                    unsigned short cols,
                    unsigned short rows,
                    unsigned short width_px,
                    unsigned short height_px) {
    struct winsize size = {.ws_row = rows, .ws_col = cols, .ws_xpixel = width_px, .ws_ypixel = height_px};
    return ioctl(master_fd, TIOCSWINSZ, &size);
}
