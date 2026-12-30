# Targets:
#   slim        Debian mínimo, con shell y wget
#   distroless  sin shell ni gestor de paquetes (por defecto)

FROM node:22-trixie-slim AS node

FROM debian:trixie-slim AS launcher
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev
COPY docker/launcher.c /launcher.c
RUN gcc -Os -static -s -Wall -Werror -o /launcher /launcher.c

FROM debian:trixie-slim AS office
ENV DEBIAN_FRONTEND=noninteractive
# "-nogui" evita X11/GTK/Mesa. Carlito y Caladea tienen las métricas de Calibri y Cambria;
# Liberation, las de Arial, Times New Roman y Courier New.
RUN apt-get update \
 && apt-get upgrade -y \
 && apt-get install -y --no-install-recommends \
      ca-certificates \
      libreoffice-writer-nogui \
      fonts-crosextra-caladea \
      fonts-crosextra-carlito \
      fonts-dejavu-core \
      fonts-liberation \
      fonts-noto-core \
      fonts-opensymbol \
      tini \
 && rm -rf /var/lib/apt/lists/* /var/cache/apt/* /var/log/* \
      /usr/lib/libreoffice/share/gallery \
      /usr/lib/libreoffice/share/template \
      /usr/lib/libreoffice/share/wizards \
 && fc-cache -f
COPY docker/hardening.xcd /usr/lib/libreoffice/share/registry/hardening.xcd

FROM office AS rootfs
COPY docker/closure.sh /closure.sh
RUN bash /closure.sh libreoffice-writer-nogui fontconfig-config tini \
      fonts-crosextra-caladea fonts-crosextra-carlito fonts-dejavu-core \
      fonts-liberation fonts-noto-core fonts-opensymbol \
 && mkdir -p /rootfs/etc /rootfs/var/cache /rootfs/usr/bin \
 && cp -a /etc/fonts /etc/libreoffice /rootfs/etc/ \
 && cp -a /var/cache/fontconfig /rootfs/var/cache/ \
 && cp /usr/lib/libreoffice/share/registry/hardening.xcd /rootfs/usr/lib/libreoffice/share/registry/ \
 && rm /rootfs/usr/lib/libreoffice/program/xpdfimport
# soffice es un script de shell: en distroless lo reemplaza este lanzador
COPY --from=launcher /launcher /launcher
RUN rm -f /rootfs/usr/bin/libreoffice \
 && cp /launcher /rootfs/usr/bin/libreoffice \
 && ln -sf libreoffice /rootfs/usr/bin/soffice

FROM office AS slim
LABEL maintainer="Jose GUEVARA <jose@jewif.com>"
RUN apt-get update \
 && apt-get install -y --no-install-recommends wget \
 && rm -rf /var/lib/apt/lists/* /var/cache/apt/* /var/log/* \
 && find / -xdev -type f -perm /6000 -exec chmod a-s {} + \
 && useradd --uid 65532 --user-group --no-create-home --home-dir /tmp --shell /usr/sbin/nologin nonroot
COPY --from=node /usr/local/bin/node /usr/local/bin/node
ENV HOME=/tmp LANG=C.UTF-8
USER 65532:65532
# LibreOffice deja procesos huérfanos (gpg, gpgconf); tini los recoge
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["libreoffice", "--version"]

FROM gcr.io/distroless/cc-debian13:nonroot AS distroless
LABEL maintainer="Jose GUEVARA <jose@jewif.com>"
COPY --from=rootfs /rootfs/ /
COPY --from=node /usr/local/bin/node /usr/local/bin/node
ENV HOME=/tmp LANG=C.UTF-8
USER 65532:65532
# LibreOffice deja procesos huérfanos (gpg, gpgconf); tini los recoge
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["libreoffice", "--version"]
