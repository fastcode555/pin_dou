# PinDou — Patrones de cuentas Hama

[简体中文](../../README.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | **Español**

Convierte cualquier imagen en un patrón de cuentas para planchar (tipo Hama):

- para minicuentas de 2,6 mm sobre placas cuadradas;
- dividido automáticamente por placas;
- con el código de color en cada cuenta.

Puedes seguirlo en la pantalla o imprimirlo a escala 1:1 y ponerlo debajo de la placa.

Funciona en Android, iOS, macOS, Windows y Linux.

**[⬇ Descargar la última versión](https://github.com/fastcode555/pin_dou/releases/latest)**

## Ejemplos

Cada imagen se convirtió en patrones de 52×52, 78×78 y 104×104 casillas (haz clic para ampliar).

| Original | 52 × 52 | 78 × 78 | 104 × 104 |
|:---:|:---:|:---:|:---:|
| <img src="../../pictures/1_picture.jpg" width="180"> | <a href="../../pictures/1_52x52.jpg"><img src="../../pictures/1_52x52.jpg" width="180"></a> | <a href="../../pictures/1_78x78.jpg"><img src="../../pictures/1_78x78.jpg" width="180"></a> | <a href="../../pictures/1_104x104.jpg"><img src="../../pictures/1_104x104.jpg" width="180"></a> |
| <img src="../../pictures/2_picture.jpg" width="180"> | <a href="../../pictures/2_52x52.jpg"><img src="../../pictures/2_52x52.jpg" width="180"></a> | <a href="../../pictures/2_78x78.jpg"><img src="../../pictures/2_78x78.jpg" width="180"></a> | <a href="../../pictures/2_104x104.jpg"><img src="../../pictures/2_104x104.jpg" width="180"></a> |

Una imagen de patrón exportada incluye:

- el código de color en cada cuenta;
- números de fila y columna en los bordes;
- una línea gruesa cada 13 casillas para contar fácilmente;
- las divisiones entre placas;
- abajo, la lista de colores ordenada por cantidad de cuentas.

<p align="center"><img src="../../pictures/2_52x52.jpg" width="640"></p>

## Funciones

### De la imagen al patrón

- **Importar**:
  - elige una foto de la galería o haz una foto;
  - en el ordenador, abre un archivo;
  - puedes hacer primero un recorte aproximado.
- **Quitar el fondo** (opcional):
  - recorte automático (en el móvil, con la detección de sujeto del sistema);
  - quitar un fondo de color liso;
  - varita mágica;
  - borrador y restaurar.
- **Tamaño y encuadre**:
  - por placas: elige el tipo de placa (52, 78 o 104 pines) y cuántas placas a lo ancho y a lo alto;
  - por ancho: indica el ancho final en cm.

  Después arrastra y amplía la vista previa para elegir la zona que quieres conservar. El dibujo puede ir centrado o alineado arriba a la izquierda.
- **Generar**:
  - paletas MARD 221 y MARD 291;
  - ajustes predefinidos: dibujo animado, retrato, mascota;
  - ajustes de brillo, contraste, suavizado y tramado;
  - limpieza de cuentas sueltas y color mayoritario por casilla;
  - líneas de cómic: refuerza las líneas oscuras que ya tiene la imagen, como ojos y boca;
  - «Solo mis colores» usa solo los colores de tu inventario;
  - comparación del original y el patrón lado a lado.

### Edición y montaje

- **Editor**:
  - pincel, borrador, cuentagotas, bote de pintura y reemplazar un color;
  - deshacer y rehacer;
  - mostrar u ocultar los códigos de color y la cuadrícula;
  - atajos de teclado y zoom con la rueda del ratón en el ordenador.
- **Vista de placas**:
  - las placas se llaman A1, A2, B1… (letras para filas, números para columnas);
  - cada placa tiene su propio patrón y recuento de cuentas;
  - al compararlo con tu inventario verás qué colores alcanzan y cuáles faltan.
- **Modo montaje**:
  - una placa ocupa toda la pantalla; pasa a la placa anterior o siguiente;
  - toca un color para resaltar solo ese color;
  - toca las casillas para marcarlas como colocadas;
  - mantén pulsado un color para marcarlo entero de una vez;
  - se muestra el porcentaje completado y el progreso se guarda solo;
  - admite modo espejo, y la pantalla no se apaga mientras trabajas.

### Exportar e imprimir

- **Imágenes**:
  - el patrón completo o una imagen por placa, en PNG o JPG;
  - en el móvil, guárdalas en la galería o compártelas;
  - en el ordenador, guárdalas en archivos.
- **PDF imprimible 1:1**:
  - a tamaño real según la separación de pines calibrada;
  - una regla de calibración de 10 cm en cada página;
  - papel A4 o A3;
  - las placas que no caben en una hoja se reparten en varias páginas, con las líneas de unión marcadas;
  - al final, una miniatura del patrón completo y la lista de cuentas.
- **Lista de cuentas**: cópiala o compártela para ir de compras.
- **Espejo**: invierte izquierda y derecha, para planchar por detrás o poner el patrón bajo la placa.

### Proyectos y ajustes

- **Mis proyectos**: se guardan en el dispositivo; duplicar, renombrar y borrar.
- **Mis cuentas**: registra, para cada paleta, qué colores tienes y cuántos.
- **Ajustes**:
  - paleta, placa y papel de impresión por defecto;
  - numeración de la imagen completa: empezar de nuevo en 1 en cada placa o numerar seguido en toda la imagen;
  - calibrar la separación de pines midiendo del pin 1 al 52 de una placa de 52;
  - encogimiento al planchar;
  - corrección de valores de color.

## Descarga

Descarga el paquete para tu plataforma en [Releases](https://github.com/fastcode555/pin_dou/releases/latest).

- Con cada push se genera una versión nueva.
- El número de versión es la hora de compilación en hora de Pekín (año, mes, día, hora, minuto).

| Plataforma | Archivo | Nota |
|---|---|---|
| Android | `*-android.apk` | Instalación directa |
| iOS | `*-ios-unsigned.ipa` | Sin firmar; fírmalo tú o instálalo con una herramienta de sideloading |
| macOS | `*-macos.dmg` | Arrástralo a Aplicaciones; si se bloquea la primera apertura: clic derecho → Abrir |
| Windows | `*-windows-setup.exe` | Instalador |
| Linux | `*-linux-x64.tar.gz` | Descomprime y ejecuta `pin_dou` |

La interfaz de la aplicación está en chino simplificado.

## Desarrollo

Hecho con Flutter 3.27.

La interfaz depende de [flutter_tailwind](https://github.com/fastcode555/flutter_tailwind):

- es una dependencia por ruta: clónalo junto a este repositorio;
- se necesita el commit `b7dfcd4` o posterior.

```bash
git clone https://github.com/fastcode555/flutter_tailwind.git ../flutter_tailwind
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generar el código de drift
flutter run
flutter test
```

## Datos

Los datos de las paletas provienen de [HansBug/pindou-color-data](https://github.com/HansBug/pindou-color-data) (MIT).
