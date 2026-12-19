#pragma once

#include <sys/types.h>

/// forkpty() + execve() with everything prepared by the caller, so the child runs only
/// async-signal-safe calls: reset signal dispositions and mask, chdir, close inherited
/// descriptors, execve. Returns the child pid (and the master fd through `master_fd`),
/// or -1 with errno set. The master fd is close-on-exec in the parent.
pid_t mt_forkpty_exec(int *master_fd,
                      const char *path,
                      char *const argv[],
                      char *const envp[],
                      const char *cwd,
                      unsigned short cols,
                      unsigned short rows,
                      unsigned short width_px,
                      unsigned short height_px);

/// TIOCSWINSZ on the master. Returns 0 or -1 with errno.
int mt_pty_set_size(int master_fd,
                    unsigned short cols,
                    unsigned short rows,
                    unsigned short width_px,
                    unsigned short height_px);
