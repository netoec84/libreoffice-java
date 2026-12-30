# libreoffice-java

Imagen mínima para convertir documentos de texto (`.odt`, `.docx`, `.doc`, `.rtf`) a PDF con
LibreOffice Writer. Incluye Node.js 22. Pese al nombre, **ya no incluye Java**: la conversión no lo usa.

| Tag | Target | Contenido |
|---|---|---|
| `latest` | `slim` | Debian mínimo, con shell y `wget` |
| `distroless` | `distroless` | Sin shell ni gestor de paquetes |
| `legacy` | — | Imagen anterior (root, Java, LibreOffice completo). Sin actualizaciones |

Ambas corren como UID 65532, con `tini` como entrypoint (no lo sobrescribas), y no incluyen `npm`, Calc, Impress, xvfb ni fuentes CJK.

## Uso

```bash
docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL \
  --security-opt no-new-privileges -v "$PWD:/work" -u "$(id -u):$(id -g)" \
  netoec84/libreoffice-java:distroless \
  libreoffice -env:UserInstallation=file:///tmp/lo --headless \
  --convert-to pdf --outdir /work /work/documento.odt
```

Un documento puede referenciar recursos remotos: si procesas archivos de terceros, restringe la
salida a la red del contenedor. Las macros están deshabilitadas en la imagen.

En una imagen derivada de `distroless` no funcionan `RUN` ni `HEALTHCHECK` en forma de shell; usa la
forma exec, por ejemplo:

```dockerfile
HEALTHCHECK CMD ["node", "-e", "fetch('http://localhost:3000/health').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"]
```

## Vulnerabilidades

El CI falla solo con HIGH/CRITICAL que ya tienen parche. Las que no lo tienen aparecen en el resumen
de cada ejecución, sin bloquear.

## Desarrollo

```bash
docker build --target distroless -t libreoffice-java:distroless .
test/smoke.sh libreoffice-java:distroless
```
