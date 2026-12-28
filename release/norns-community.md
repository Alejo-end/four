# norns community catalog entry (draft)

Submit after the lines thread exists: a pull request to monome/norns-community that adds
this object to the `entries` list in `community.json`. No project named four is in the
catalog yet (checked 2026-12-28).

```json
{
  "project_name": "four",
  "project_url": "https://github.com/Alejo-end/four",
  "author": "Alejo-end",
  "description": "A live sampler: four stereo tracks to loop, stretch, grain and filter.",
  "discussion_url": "TODO: the lines thread",
  "documentation_url": "https://github.com/Alejo-end/four/blob/main/doc/manual.md",
  "tags": ["sampler", "looper", "granulator", "audio_fx", "grid", "midi"]
}
```

Checklist:

- [x] The script is `four.lua` at the top of the repository, so `;install` works.
- [x] The header names the version and the author.
- [ ] The header's lines link: replace `llllllll.co/t/TODO` in `four.lua` after the post.
- [x] License: GPL v3 (LICENSE).
- [x] Picture: doc/four-on-device.png. The screen pictures are in doc/ui/.
- [x] Tags: the six above are tags the catalog already uses.
