#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

static void shim_log(const char *fmt, const char *a, const char *b)
{
	int fd = open("/tmp/mknod-bind-shim.log", O_WRONLY | O_CREAT | O_APPEND, 0644);
	if (fd < 0)
		return;
	char buf[1024];
	int n = snprintf(buf, sizeof buf, fmt, a ? a : "(null)", b ? b : "(null)");
	if (n > 0)
		(void)!write(fd, buf, (size_t)n);
	close(fd);
}

static void make_parents(char *path)
{
	for (char *p = path + 1; *p; p++) {
		if (*p != '/')
			continue;
		*p = '\0';
		if (mkdir(path, 0755) < 0 && errno != EEXIST)
			;
		*p = '/';
	}
}

static int place_node(const char *path, mode_t mode)
{
	if (!S_ISCHR(mode) && !S_ISBLK(mode))
		return -1;

	struct stat st;
	if (lstat(path, &st) == 0)
		return 0;

	char copy[4096];
	snprintf(copy, sizeof copy, "%s", path);
	make_parents(copy);

	int fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
	if (fd < 0) {
		if (errno == EEXIST)
			return 0;
		shim_log("shim: create failed path=%s err=%s", path, strerror(errno));
		return -1;
	}
	close(fd);

	const char *base = strrchr(copy, '/');
	base = base ? base + 1 : copy;

	char src[4096];
	struct stat sst;
	snprintf(src, sizeof src, "/dev/%s", base);
	if (stat(src, &sst) < 0 || !(S_ISCHR(sst.st_mode) || S_ISBLK(sst.st_mode))) {
		snprintf(src, sizeof src, "/dev/null");
		if (stat(src, &sst) < 0) {
			chmod(path, 0666);
			shim_log("shim: plain file (no source) path=%s base=%s", path, base);
			return 0;
		}
	}

	if (mount(src, path, NULL, MS_BIND, NULL) < 0) {
		chmod(path, 0666);
		shim_log("shim: plain file (bind failed) path=%s src=%s", path, src);
		return 0;
	}

	shim_log("shim: bound node path=%s src=%s", path, src);
	return 0;
}

int mknod(const char *path, mode_t mode, dev_t dev)
{
	static int (*real)(const char *, mode_t, dev_t);
	if (!real)
		real = dlsym(RTLD_NEXT, "mknod");
	if (real && real(path, mode, dev) == 0)
		return 0;
	int saved = errno;
	if ((saved == EPERM || saved == EACCES) && place_node(path, mode) == 0)
		return 0;
	errno = saved;
	return -1;
}

int mknodat(int dirfd, const char *path, mode_t mode, dev_t dev)
{
	static int (*real)(int, const char *, mode_t, dev_t);
	if (!real)
		real = dlsym(RTLD_NEXT, "mknodat");
	if (real && real(dirfd, path, mode, dev) == 0)
		return 0;
	int saved = errno;
	if (saved == EPERM || saved == EACCES) {
		char full[4096];
		if (path[0] == '/' || dirfd == AT_FDCWD) {
			snprintf(full, sizeof full, "%s", path);
		} else {
			char linkbuf[4096];
			snprintf(linkbuf, sizeof linkbuf, "/proc/self/fd/%d", dirfd);
			ssize_t n = readlink(linkbuf, full, sizeof full - 1);
			if (n > 0) {
				full[n] = '\0';
				size_t len = strlen(full);
				snprintf(full + len, sizeof full - len, "/%s", path);
			} else {
				snprintf(full, sizeof full, "%s", path);
			}
		}
		if (place_node(full, mode) == 0)
			return 0;
	}
	errno = saved;
	return -1;
}

int __xmknod(int ver, const char *path, mode_t mode, dev_t *dev)
{
	(void)ver;
	return mknod(path, mode, dev ? *dev : 0);
}

int __xmknodat(int ver, int dirfd, const char *path, mode_t mode, dev_t *dev)
{
	(void)ver;
	return mknodat(dirfd, path, mode, dev ? *dev : 0);
}
