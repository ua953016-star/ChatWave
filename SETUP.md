# ChatWave — Standalone Setup (no Claude needed)

This version runs entirely on your own **free Supabase** backend. Once set up, it works on any website host, with real accounts, real database, real cross-device messaging — nothing here depends on Claude.

## 1. Create your Supabase project
1. Go to https://supabase.com and sign up (free).
2. Click **New project**. Pick any name/region, set a database password (save it somewhere safe), and wait ~2 minutes for it to finish provisioning.

## 2. Run the database schema
1. In your new project, open **SQL Editor** (left sidebar).
2. Click **New query**.
3. Open `schema.sql` from this folder, copy its entire contents, paste into the editor.
4. Click **Run**. You should see "Success. No rows returned."

This creates: `profiles`, `chats`, `chat_members`, `messages` — with Row Level Security so users can only ever see chats they're part of — plus a trigger that gives every new signup a unique 6-digit ChatWave ID automatically.

## 3. Get your API keys
1. Go to **Project Settings → API**.
2. Copy the **Project URL** (looks like `https://xxxxxxxx.supabase.co`).
3. Copy the **anon public** key (a long string — this one is safe to use in frontend code by design).

## 4. Configure index.html
Open `index.html` in a text editor, find this near the top of the `<script>` tag:

```js
const SUPABASE_URL = 'YOUR_SUPABASE_PROJECT_URL';
const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_PUBLIC_KEY';
```

Replace both with the values from step 3, save the file.

## 5. Run it
- **Quickest test:** just double-click `index.html` to open it in your browser. Sign up, then open it in another browser (or incognito window) and sign up as a second person to test messaging between two accounts.
- **To actually install/host it:** upload `index.html` to any static host — GitHub Pages, Netlify, Vercel (all have free tiers), or your own web server. No build step needed; it's one plain HTML file.

## What works right now
- Real email/password signup & login (Supabase Auth)
- A unique 6-digit ChatWave ID per user, generated server-side
- Starting a direct chat with anyone by their ChatWave ID
- Real-time messaging that syncs instantly between devices
- Row-level security: nobody can read a chat they're not a member of

## What's intentionally not in this first cut (by design, to ship something real rather than something broken)
- Group chat creation UI (the database already supports groups — `chats.type = 'group'` and adding multiple `chat_members` rows; the UI for creating one isn't wired up yet)
- Photo/video sharing (needs Supabase Storage + upload UI)
- Voice/video calling (needs WebRTC + a TURN service)
- Status updates, AI assistant, push notifications
- Password reset email flow (Supabase supports it; needs a few more lines of UI)
- The polished violet/rose visual design from the Claude-hosted version (this build is simpler, functional-first)

Each of these is a reasonable next step — tell me which one to build next, and we'll keep going the same way: real code, against your own Supabase project, nothing tied to Claude.
