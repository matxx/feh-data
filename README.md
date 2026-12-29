# feh-data

Files were served directly from Github and Github does not deliver files over HTTP that are more than ~4Mo. So I had to obfuscate some long keys of my payloads as a workaround. You can find the list of those keys [there](https://github.com/matxx/feh-peeler/blob/main/utils/types/obfuscated-keys.ts).

Nowadays files are uploaded to S3 and served via Cloudfront but I never stopped using those obfuscated keys.

## Folders

- `data/`: the files made from the files of the game. Some of them still have fields read from the websites (`units.json` and `skills.json` for example);
- `scraped/`: the files made from the websites (Fandom and Game8).

`scraped/units-extras.json` and `scraped/skills-extras.json` have the fields that only the websites know, or know better than the files of the game (release dates, seasonal units...). They override the ones of `data/units.json` and `data/skills.json`, which can be missing or guessed for the units just added to the game.

`scraped/units-links.json` and `scraped/skills-links.json` have the IDs of their pages on Fandom, Game8, the official guide and the FEH pass. They are never guessed.

Both are published in the same folder (`commits/<hash>/`), so a filename can not be in both.

[feh-scrapper](https://github.com/matxx/feh-scrapper) makes the files of `scraped/` and most of the ones of `data/`, in the `Scrap` workflow.

The following files only need the files of the game. [feh-data-builder](https://github.com/matxx/feh-data-builder) makes them, in the `Build data` workflow, after each update of feh-data-builder or of feh-assets-json:

- `data/skills-effects.json`: the effects of the skills, read by the battle simulator of feh-peeler;
- `data/maps.json`: the maps of the game with their enemies;
- `data/enemies.json`: the enemies and the skills of these maps that no hero has.
