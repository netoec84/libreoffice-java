/* Sustituye al script de shell "soffice" en distroless. oosplash localiza su
 * instalación a partir de argv[0], así que necesita recibir la ruta absoluta. */
#include <stdio.h>
#include <unistd.h>

int main(int argc, char **argv) {
    (void)argc;
    argv[0] = "/usr/lib/libreoffice/program/oosplash";
    execv(argv[0], argv);
    perror(argv[0]);
    return 127;
}
