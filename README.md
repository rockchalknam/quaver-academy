# Quaver: Heron Edition Academy

Daily rhythm drills for Mr. Nam's Video Game Design class at View Ridge Middle School.
Students train from 1K to 4K, then build their own maps in the editor.

**Live page:** https://rockchalknam.github.io/quaver-academy/

## Credits
- **Quaver** is made by the Quaver team: https://quavergame.com
- Steam-free standalone classroom build shared by Quaver developer Adri (GitHub: Adrriii)
- Exercise format inspired by the GD Creator School community

## What's here
- `index.html` : the Academy page (exercises, ranks, turn-in links, daily challenges)
- `Play_QuaverHeronEdition.bat` : student launcher. Copies the game from the classroom drive to the laptop and makes a desktop shortcut
- `tools/build_maps.py` : builds the Academy and Studio maps (original music + charts). Run `python build_maps.py`, needs numpy, Pillow and ffmpeg

## Updating
- Change exercises, form links and sheet links in the **SETTINGS** section at the top of the script in `index.html`
- Song and map updates go on the classroom drive's `Songs` folder. Students get them the next time they open the game
