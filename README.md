# ¡GOMAZO!

Pelea de gomitas para 2 a 8 jugadores. Todos contra todos, en equipos, fútbol, básquet, escalada y más minijuegos, con bots, armas y arenas que se mueven.

- **Windows**: hasta 8 personas en la misma PC con controles Xbox, PlayStation o genéricos, y teclado.
- **Android**: controles en pantalla o Bluetooth. Cada quien puede entrar desde su celular a la sala de la PC, o usarlo solo como control.
- **En línea** (beta): salas con código, sin servidor, mezclando PC y celulares.
- En español y en inglés.

Cómo se juega: [LEEME.txt](LEEME.txt) · [README.txt](README.txt) (English)

## Abrir el proyecto

Hecho con [Godot 4.6.3](https://godotengine.org). Abre `project.godot`.

```
godot --headless --path . --import
godot --headless --path . --export-release Windows salida/GOMAZO.exe
FIRMA=/carpeta/privada tools/apk.sh salida/GOMAZO.apk     # la carpeta tiene gomazo.keystore y clave; nunca van en el repositorio
```

Pruebas: `tests/compila.gd`, `tests/idioma.py`, `tests/regresion.sh`, `tests/ui.sh`, `tests/red.sh`, `tests/cerca.sh`. Cada una explica su uso en las primeras líneas.

Licencias del motor y las tipografías: [LICENCIAS.txt](LICENCIAS.txt)
