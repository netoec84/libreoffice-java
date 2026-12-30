#!/bin/bash
# Copia a /rootfs el cierre de dependencias de los paquetes dados, sin herramientas de sistema.
set -euo pipefail
# Lo que ya trae distroless/cc, más lo que sólo sirve para instalar o administrar el sistema.
# libpoppler y libcurl-gnutls sólo los usa la importación de PDF (xpdfimport).
# El resto de curl, krb5 y sqlite no se puede quitar: sin ellos soffice no carga o no exporta a PDF.
EXCLUDE=" libc6 libc-bin base-files netbase tzdata debconf debconf-2.0 cdebconf dpkg perl-base perl ucf sensible-utils coreutils bash dash init-system-helpers adduser passwd login gcc-14-base gnupg gnupg-l10n gpg gpg-agent gpgconf gpgsm dirmngr pinentry-curses fontconfig libpoppler147 libcurl3t64-gnutls "
declare -A seen; queue=("$@")
while ((${#queue[@]})); do
  p=${queue[0]}; queue=("${queue[@]:1}")
  [[ -n ${seen[$p]:-} || $EXCLUDE == *" $p "* ]] && continue
  dpkg-query -Wf '${db:Status-Abbrev}' "$p" 2>/dev/null | grep -q ^ii || continue
  seen[$p]=1
  while read -r d; do [[ -n $d ]] && queue+=("$d"); done < <(dpkg-query -Wf '${Depends},${Pre-Depends}\n' "$p" | tr ',|' '\n\n' | sed -E 's/\(.*//; s/:any//; s/[[:space:]]//g')
done
mkdir -p /rootfs/usr/lib /rootfs/var/lib/dpkg/status.d
for p in "${!seen[@]}"; do
  # status.d es donde los escáneres (Trivy, Grype) leen los paquetes en distroless
  dpkg-query -s "$p" > "/rootfs/var/lib/dpkg/status.d/$p"
  dpkg-query -L "$p"
done | sed -E 's#^/(lib|lib64|bin|sbin)/#/usr/\1/#' | sort -u |
  grep -vE '^/usr/share/(man|info|locale|lintian|bug|doc-base)/|^/usr/share/doc/.*/(changelog|NEWS|README)' |
  while read -r f; do if [[ -f $f || -L $f ]]; then echo "$f"; fi; done > /tmp/files
tar -C / -cf - -T <(sed 's#^/##' /tmp/files) | tar -C /rootfs -xf -
printf '%s\n' "${!seen[@]}" | sort > /tmp/packages
