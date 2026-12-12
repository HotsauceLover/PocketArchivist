# Pocket Archivist

An in-game parchment field guide for WoW Forever. Search a quest, item or NPC for a landmark, drop source or turn-in. The book reads the installed QuestieDB database and your character's quest log. Handwritten directions cover selected quests.

## Install

Install the Forever build of QuestieDB. Download the **PocketArchivist** add-on ZIP and extract its PocketArchivist folder into `World of Warcraft/_forever_/Interface/AddOns/`. For an update, replace the existing PocketArchivist files and restart the game. [Latest release](https://github.com/HotsauceLover/PocketArchivist/releases/latest) · [QuestieDB on CurseForge](https://www.curseforge.com/wow/addons/questiedb)

| In game | Opens |
| --- | --- |
| `/pa` | Your current quests |
| **Help** or `/pa help` | The introduction, addressed to your current character |
| `/pa updates` | Release notes and the automatic update page setting |
| Book icon beside Back in the native quest details | The selected quest |
| `/pa 99162` | Treacherous Cold |
| `/pa item Deviate Hide` | Item sources and active quest connections |
| `/pa npc Deviate Viper` | The creature entry |
| Hover and press your lookup key | The item or NPC under the mouse |
| `/pa center` | The book at the center of the screen |

Choose the hover shortcut under **Options → Keybindings → Pocket Archivist**. The add-on assigns no default key. [Player guide](PocketArchivist/README.txt)

The introduction opens once per account, including when upgrading from 0.4.0. Choose **Open the Archive** to go to your quests, or close the book to dismiss it. Meaningful updates get a single page covering the editions you missed. Routine fixes get a chat line. Under **Help → Release notes**, you can turn off automatic update pages.

Click a teal name in an entry to follow a quest, item, or NPC. Back retraces
up to 32 links and restores your place, including expanded source lists.
Starting a new search or closing the book clears this trail.

**Notebook** reopens the last eight entries you looked up on this character. Use **Bookmark** to keep a page or **Add note** to write a short reminder on a quest, item, or NPC. Bookmarks and notes are available to your other characters. The **Notes** tab also lists entries you wrote on without bookmarking them.

## License

Copyright (C) 2026 HotsauceLover. Pocket Archivist is licensed under the GNU General Public License, version 3 (GPL-3.0-only). [Full license](LICENSE)

## Release to GitHub and CurseForge

Pushes to main and pull requests run the checks and build a downloadable test artifact. A manual **Run workflow** also produces a test build. Pushing a version tag such as `v0.3.1` creates a GitHub Release and attaches the tested add-on ZIP. The tag must match the Version field in the TOC. Tags such as `v0.3.1-beta.1` create prereleases.

To enable automatic CurseForge uploads, create a World of Warcraft add-on project on CurseForge. In this GitHub repository, go to **Settings → Secrets and variables → Actions**, then add these two values.

| Setting type | Name | Value |
| --- | --- | --- |
| Repository secret | `CF_API_TOKEN` | A CurseForge Authors upload token for an account with access to the project |
| Repository variable | `CURSEFORGE_PROJECT_ID` | The numeric Pocket Archivist project ID |

Once configured, the next version tag uploads the same ZIP to CurseForge, targets the exact Forever patch in the TOC and declares QuestieDB as a required dependency. Successful uploads show their CurseForge file ID on the GitHub release asset. CurseForge controls review and publication. [CurseForge author tokens](https://authors.curseforge.com/account/api-tokens) · [CurseForge upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api)

For a release, update the add-on version in the TOC and player guide, update CHANGELOG.md, and append a short entry to `Guide.lua`'s release list. Set `page = true` for a change that warrants an automatic page. A routine fix only needs the version and text. Commit and push to main, then push the matching version tag. The release job can be rerun for that same tag after setting up CurseForge. For a local ZIP, run `python3 scripts/build.py` using Python 3.9 or newer.

If a transfer loses its response, the GitHub asset label shows “CurseForge upload pending.” Check the project's Files tab. If the file arrived, edit the GitHub asset label to end in “CurseForge file 12345” using its actual ID. If it did not arrive, clear the label and rerun the release job. This preserves one upload per tag.
