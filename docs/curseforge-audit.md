# CurseForge audit

Every change made to this project's CurseForge pages through the browser: the plan, the backup, the approvals, what was done and the review. Append only; entries are kept at least 2 weeks (wow-mod-seo `references/curseforge-ui.md` §5).

## 2026-12-19: gallery, description and relations

- **Plan:** CurseForge update plan page, rows 2.1.1 to 2.4.2: delete the 5 live gallery images; upload `01 - demo-scope.png` to `04 - settings.png` with their names and descriptions (01 featured); replace the description with `docs/curseforge-description.md` at f78fa81; add 8 optional dependencies; optionally move the project's Source and Issues links off GitHub.
- **Approved:** all 12 rows ticked; "Proceed with UI driven update" clicked 2026-12-19 18:49 UTC. Every ticked row matched the plan's row hash.
- **Backup:** `docs/curseforge-backup/2026-12-19/`: the live description from the editor (18:52 UTC), the 5 gallery images at full size with their captions, and `state.json` (no relations; wiki link; source setting).
- **Done (18:53 to 19:00 UTC), on project id 1840703 only:**
  - 2.1.1 to 2.1.5: Select All, then "Delete (5)" and its confirmation. The page said "There was an error when deleting the image", but the delete request returned 200 and the server's list was empty; not retried.
  - 2.2.1 to 2.2.4: uploaded the 4 images one at a time from `CurseForge uploads/AltScope/`, then set each title and description and turned Featured off on 02 to 04. Read back twice from the server: order 01 to 04, the approved titles and descriptions, only 01 featured.
  - 2.3.1: the description editor got the approved text (byte-identical to the file at f78fa81), saved. After a reload it matches word for word, links unchanged, no GitHub links.
  - 2.4.1: Default Relations: Altoholic (13402), DataStore (20204), Titan Panel (489), Bagnon (1592), ArkInventory (3651), Syndicator (988370), Baganator (914482), ForeverPlus (1701598), each Optional Dependency, picked by project id and author; saved, and the reloaded page lists all 8. Default relations apply to files uploaded from now on.
- **Not done:** 2.4.2 skipped and returned for a decision. The project has no Source or Issues link to GitHub (Source says the code isn't public), but its Wiki link points to the Waterboy Reimagined repository's README, not AltScope's.
- **Validation:** pending: the review page, checked in incognito.

## 2026-12-20: GitHub social link and source (plan section 16)

- **Plan:** CurseForge update plan page, section 16 "GitHub links" (project 1840703): General → Social Links → Add Socials → Github: https://github.com/MatthewSokol/AltScope; Source → Source Code: GitHub, https://github.com/MatthewSokol/AltScope; Automatic Packaging stays "No automatic packaging". The repo was already public.
- **Approved:** all 15 rows of section 16 ticked and "Proceed with UI driven update" clicked 2026-12-20 17:58 UTC (ticked content matched each row's hash).
- **Backup:** `docs/curseforge-backup/2026-12-20/links.json`: social links and source settings as read at 17:58 UTC, before the change (no social links; source not public).
- **Done (2026-12-20, finished by 18:07 UTC):** sign-in checked first; social link added and General saved ("Changes saved successfully"); source set to GitHub with the repo URL and saved. Read back: social link GitHub (type 13) https://github.com/MatthewSokol/AltScope; source host GitHub, https://github.com/MatthewSokol/AltScope, no automatic packaging.
- **Not done:** nothing.
- **Validation:** pending: the validation page, checked in incognito.

## 2026-12-20: base slug (project 1840703)

- **Plan:** "AltScope CurseForge slug change" approval page, rows 1.1 (slug `altscope-alts-you-can-trade-with` -> `altscope`) and 1.2 (the description's Support link to the new address). Why: the slug should be the brand alone (wow-mod-seo 0.10.0), after another author's project took a base slug the user wanted for another mod. `altscope` was free (cfwidget 404, 2026-12-20).
- **Approved:** in chat, 2026-12-20 23:32 UTC: "Approve both rows".
- **Backup:** `docs/curseforge-backup/2026-12-20/`: General settings (name, slug, categories) read 23:32:25 UTC and the description from the editor, read 23:32:35 UTC.
- **Done, on project id 1840703 only:**
  - 1.1: Slug set to `altscope` on the General tab, saved ("Changes saved successfully"), read back after a reload at 23:33:05 UTC. The Project Page link now points at `/wow/addons/altscope`. The name is unchanged.
  - 1.2: In the description editor, only the URL in the Support line was replaced, then saved. The first reload (23:33:37 UTC) still showed the old line (a stale read); a reload at 23:34:17 UTC showed the new link, the same 79 lines and a text 24 characters shorter: nothing else changed.
- **Old URL:** at 23:34 UTC the public site still served the page at the old address and answered 404 at `/wow/addons/altscope` (public pages lag). To be rechecked; the result goes here.
- **Repo:** TOC `## X-Website`, the README's Support link and `docs/curseforge-description.md` point at the new address (ships with the next build).
- **Validation:** pending: "AltScope CurseForge slug check" page, checked in incognito.
