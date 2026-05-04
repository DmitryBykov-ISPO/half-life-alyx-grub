# Half-Life: Alyx GRUB Theme

GRUB2 boot loader theme inspired by **Valve's Half-Life: Alyx** and **Half-Life 2**. Hand-picked wallpapers (Alyx Vance, Gordon Freeman, City 17, the Combine, headcrabs, the G-Man) in three resolutions: **1366×768**, **1920×1080**, **2560×1440**.

The installer detects your screen, lets you pick a single wallpaper or set up a **random pool** that rotates every boot.

> Тема загрузчика GRUB2 в стилистике **Half-Life: Alyx** и **Half-Life 2** от Valve. Отобранные вручную обои (Аликс Вэнс, Гордон Фримен, Сити-17, Альянс, хедкрабы, Джи-мэн) в трёх разрешениях: **1366×768**, **1920×1080**, **2560×1440**.
>
> Установщик сам определяет разрешение экрана, даёт выбрать конкретные обои или собрать **рандом-пул**, в котором каждая загрузка показывает другую картинку.

---

## Quick install | Быстрый старт

```bash
git clone https://github.com/DmitryBykov-ISPO/half-life-alyx-grub.git
cd half-life-alyx-grub
sudo ./install.sh
```

You'll be asked to pick install mode:

```
>>> Pick install mode:
  1) Single wallpaper       (one fixed background)
  2) Random one-time pick   (rolls now, then fixed)
  3) Random pool            (different wallpaper every boot)
```

For **mode 3** the installer asks which wallpapers go into the pool — `all`, individual numbers (`3,5,7`), or ranges (`1-10,15,20-24`). A small systemd service is then enabled that rotates `background.jpg` once per boot.

Reboot to see your new GRUB.

> Установщик предложит выбрать режим установки:
>
> - **1) Single wallpaper** — один фиксированный фон.
> - **2) Random one-time pick** — выбирает случайный фон сейчас и закрепляет его.
> - **3) Random pool** — каждая загрузка показывает случайный фон из пула.
>
> В режиме **3** установщик спросит, какие обои добавить в пул: можно ввести `all` (все), конкретные номера (`3,5,7`) или диапазоны (`1-10,15,20-24`). Затем включается небольшой systemd-сервис, который раз в загрузку обновляет файл `background.jpg`.
>
> После установки перезагрузись — увидишь новый GRUB.

---

## Gallery | Галерея

Click any thumbnail to view the 1920×1080 version. Names below match what `install.sh` shows.

> Кликни на превью, чтобы посмотреть в разрешении 1920×1080. Имена под картинками — те же, что показывает `install.sh`.

<!-- GALLERY_PLACEHOLDER -->

---

## Re-pick wallpaper or change mode | Сменить обои или режим

Just re-run the installer — it overwrites everything cleanly and reapplies your new choice:

```bash
sudo ./install.sh
```

> Просто запусти установщик ещё раз — он чисто переустановит тему и применит новый выбор.

---

## Uninstall | Удаление

```bash
sudo ./uninstall.sh
```

This restores `/etc/default/grub` from the backup, removes `/boot/grub/themes/halflifealyx`, disables and removes the rotator service, and regenerates `grub.cfg`.

> Восстанавливает `/etc/default/grub` из автоматического бэкапа, удаляет `/boot/grub/themes/halflifealyx`, отключает и убирает systemd-сервис ротации, перегенерирует `grub.cfg`.

---

## Customizing | Тонкая настройка

Edit `/boot/grub/themes/halflifealyx/theme.txt` (font sizes, colors, menu layout) and then regenerate the GRUB config:

```bash
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

> Поправь `/boot/grub/themes/halflifealyx/theme.txt` (размер шрифта, цвета, расположение меню) и перегенерируй конфиг GRUB командой выше.

---

## Theme palette | Палитра темы

| Hex       | Use                                | Назначение                              |
|-----------|------------------------------------|-----------------------------------------|
| `#1E5BB8` | Combine cobalt, accents & borders  | Кобальт Альянса, акценты и рамки        |
| `#F0AA00` | HEV hazard yellow, selected item   | Сигнальный жёлтый HEV, выделенный пункт |
| `#1A1F25` | Dark steel background fallback     | Тёмная сталь, запасной фон              |
| `#C8C8C8` | Pale grey surfaces & text          | Светло-серые поверхности и текст        |
| `#A0A8B0` | Off-grey for unselected text       | Приглушённый серый, невыделенные строки |

---

## Credits & License | Авторы и лицензия

Wallpapers depict scenes and characters from **Half-Life: Alyx** / **Half-Life 2** by **[Valve Corporation](https://www.valvesoftware.com/)**. All artwork remains the property of Valve. Non-commercial fan project for personal desktop use.

Code (scripts, theme.txt, icons) — MIT, see [LICENSE](LICENSE).

> Обои изображают сцены и персонажей игр **Half-Life: Alyx** и **Half-Life 2** разработчика **[Valve Corporation](https://www.valvesoftware.com/)**. Права на арт принадлежат Valve. Это некоммерческий фанатский проект для личного использования на десктопе.
>
> Код (скрипты, `theme.txt`, иконки) распространяется под лицензией **MIT**, см. файл [LICENSE](LICENSE).
