# Gully to Glory

A cricket auction game: build your player card, pick a league, and go under the hammer.

**Play:** https://kumailrizvi.github.io/gully-to-glory/

- 10 leagues: PSL 2026 and 2025, IPL 2026, ILT20, SA20, The Hundred, Women's Hundred, BBL, BPL and WPL 2026, using real base prices, bands and records
- Live bidding with an auctioneer voice and gavel (sound can be switched off), pre-auction events, and a daily twist
- Your own jersey and player card, saveable as an image to share
- XP, levels, badges and daily streaks
- Shared leaderboard, a real-players comparison and a hall of shame

## Files
| File | What it is |
|---|---|
| `index.html` | The whole game |
| `og.png` | Preview image shown when the link is shared |
| `supabase-setup.sql` | Leaderboard setup (run first) |
| `supabase-update-v2.sql` | Hall of shame, spam limits and new leagues (run after setup) |

## Leaderboard (Supabase)
Run `supabase-setup.sql`, then `supabase-update-v2.sql`, in Supabase → SQL Editor. The page uses the project's **publishable** key, which is safe to be public; never commit the secret key.

To reset the board: `truncate public.leaderboard;`

Just for fun — prices are estimates from each league's real numbers.
