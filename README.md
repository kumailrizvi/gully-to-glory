# Auction night

A cricket auction game: build a player card, go under the hammer in PSL, IPL, ILT20 or SA20, earn XP and badges, and climb a shared leaderboard.

## Going live

About 10 minutes, all free tiers.

## 1. Supabase (the leaderboard)
1. Go to supabase.com and create a new project (any name, pick a region near your friends).
2. Open **SQL Editor → New query**, paste everything in `supabase-setup.sql`, press **Run**.
3. Open **Project Settings → API** and copy two things:
   - **Project URL** (looks like `https://abcdxyz.supabase.co`)
   - **anon public** key (a long string starting `eyJ…`). It's designed to be public, so it's safe in a web page.

## 2. Put the keys in the page
Open `index.html` in any text editor, search for `SUPABASE_URL`, and fill in the two lines:

```js
const SUPABASE_URL="https://abcdxyz.supabase.co";
const SUPABASE_ANON_KEY="eyJ...";
```

Save the file.

## 3a. Host on GitHub Pages (free)
1. Push these files to a **public** GitHub repo (or use **Add file → Upload files** on github.com).
2. In the repo: **Settings → Pages → Build and deployment → Source: Deploy from a branch**, pick `main` and `/ (root)`, press **Save**.
3. After a minute your site is at `https://<your-username>.github.io/<repo-name>/`.

To update it, commit a new `index.html`; Pages redeploys by itself.

## 3b. Or host on Netlify
1. Go to app.netlify.com/drop.
2. Drag the folder containing `index.html` onto the page.
3. You get a link like `https://something-random.netlify.app`. Send it to friends.

Optional: sign up (free) so the site doesn't expire, then **Site configuration → Change site name** for a nicer link, e.g. `psl-auction-night.netlify.app`.

To update the site later, drag the folder onto **Deploys** in your Netlify site.

## Good to know
- Each device keeps one leaderboard row: its best sale. A lower result never replaces it.
- Nobody can edit or delete other people's scores. Someone technical could still post a fake score; it's banter, not banking.
- To reset the board: SQL Editor → `truncate public.leaderboard;`
- XP, badges and career stats stay in each person's browser.
