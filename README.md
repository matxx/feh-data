# feh-data

Files were served directly from Github and Github does not deliver files over HTTP that are more than ~4Mo. So I had to obfuscate some long keys of my payloads as a workaround. You can find the list of those keys [there](https://github.com/matxx/feh-peeler/blob/main/utils/types/obfuscated-keys.ts).

Nowadays files are uploaded to S3 and served via Cloudfront but I never stopped using those obfuscated keys.

## Folders

| Folder | Source | Made by | Workflow |
|---|---|---|---|
| `data/` | the files of the game ([feh-assets-json](https://github.com/matxx/feh-assets-json)) | [feh-data-builder](https://github.com/matxx/feh-data-builder) | `Build data`, after each update of feh-assets-json or of feh-data-builder |
| `scraped/` | the websites (Fandom, Game8...) | [feh-scrapper](https://github.com/matxx/feh-scrapper) | `Scrap`, once a day |

The two workflows are independent: a game update is published without any scrape. Both folders are published in the same one (`commits/<hash>/`), so a filename can not be in both.

### `scraped/` completes `data/`

- `units-extras.json` and `skills-extras.json` have the fields that only the websites know, or know better than the files of the game (release dates, seasonal units...). They override the ones of `data/units.json` and `data/skills.json`, which can be missing or guessed.
- `units-links.json` and `skills-links.json` have the IDs of their pages on Fandom, Game8, the official guide and the FEH pass. They are never guessed.

A unit just added to the game is in `data/` before it is in `scraped/`.

## Commits

The scope of the commits made by `bin/2_commit.sh` tells where the changes come from: `ingame` (feh-assets-json), `feh-data-builder`, `daily-scrape` or `manual-scrape`.
