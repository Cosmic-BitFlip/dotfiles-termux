#!/usr/bin/env python3
# Android não tem shm_open nem /tmp: usa memfd_create (uso: captura-patch.py nome pasta)
import re, sys
nome, d = sys.argv[1], sys.argv[2]
def sub(arq, padrao, novo):
    f = d + "/" + arq
    s, n = re.subn(padrao, lambda m: novo, open(f).read(), count=1, flags=re.S)
    print(n)
    if n != 1: sys.exit(1)
    open(f, "w").write(s)
inc = "#include <unistd.h>\n#include <sys/syscall.h>\n"
if nome == "grim":
    sub("buffer.c", r"static int anonymous_shm_open\(void\) \{.*?\n\}\n",
        inc + 'static int anonymous_shm_open(void) {\n\t(void)randname;\n\treturn syscall(__NR_memfd_create, "grim", 1);\n}\n')
    sub("meson.build", r"realtime = cc\.find_library\('rt'\)", "realtime = []")
elif nome == "wf-recorder":
    sub("src/main.cpp", r"static int backingfile\(off_t size\)\n\{.*?unlink\(name\);",
        inc + 'static int backingfile(off_t size)\n{\n    int fd = syscall(__NR_memfd_create, "wfr", 1);\n'
        '    if (fd < 0) {\n        return -1;\n    }\n\n    int ret;\n    while ((ret = ftruncate(fd, size)) == EINTR) {}\n'
        '    if (ret < 0) {\n        close(fd);\n        return -1;\n    }\n')
