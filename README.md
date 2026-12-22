# PDF Flashcards

Upload a PDF or paste your notes, and AI turns them into flashcards you can study.
One Flutter codebase runs on the web, iPhone, iPad and Android, with a small Node server that keeps the API key secret.

**[Try it live](https://pdf-flashcards-teal.vercel.app)**. Offline mode is open to everyone: choose **New**, then **Offline**.
Making decks with AI needs an access code, because it uses my free Gemini allowance.

![Studying a deck](docs/study.png)

## What it does

- **AI decks:** Gemini or Claude reads a PDF or notes and writes 5 to 20 cards. Scanned PDFs work too.
- **Offline decks:** four ready-made decks, or cards made from your notes on the device, with no AI and no internet.
- **Studying:** flip, shuffle, mark cards as mastered, review the rest, hear cards read aloud, or use the keyboard.
- **Any screen:** layouts for phone, tablet and desktop, and it installs to the Home Screen like an app.

![Choosing online or offline](docs/new-deck.png)

## How it works

```
Flutter app  ──PDF or notes──▶  server (/api/generate)  ──▶  Gemini or Claude
(app/)       ◀──deck as JSON──  (server/, holds the key)
```

**The API key never reaches the app.** Anything shipped inside an app can be read by whoever
downloads it, so the key stays in the server's environment. `npm run leak-scan` searches
everything a browser can download for the real secrets.

**AI replies are checked.** Every reply must match a schema before the app sees it, so a
bad answer becomes a clear message and not a broken deck.

**Busy models have a backup.** The server tries `gemini-3.8-flash` first, then
`gemini-3.5-flash-lite` twice. Both have a free tier. If everything fails, the app offers offline mode
and keeps what you typed.

**The free allowance is protected.** Online, no AI is called without the access code. If the code isn't
set, the server stays closed. The owner can also get a phone alert for each AI deck, which never includes
the notes, file name, code or address of the visitor.

**Offline cards follow simple rules.** The app copies definitions that are already written as one, such as
"Osmosis: ..." or "Enzymes are proteins that ...", and skips anything unclear.

## Run it

You need [Node.js 22+](https://nodejs.org). Offline mode works without a key.

```
cd server
npm install
copy .env.example .env.local      (Mac/Linux: cp .env.example .env.local)
npm run dev
```

For AI decks, put one key in `.env.local`:

- **Google Gemini:** free, no card needed, from <https://aistudio.google.com/apikey>. It has
  daily limits, and Google may use what you send on the free tier to improve its products,
  so don't upload private documents.
- **Claude:** paid, from <https://console.anthropic.com/settings/keys>. Used first if both keys are set.

The built web app isn't in this repository, so build it once with [Flutter 3.50+](https://docs.flutter.dev/get-started/install),
then open <http://localhost:3000>:

```
cd app
flutter pub get
flutter build web --release --no-web-resources-cdn -o ../server/public
```

To change the app with hot reload, keep the server running and use `flutter run -d chrome` in `app/`.

**In VS Code**, open this folder and install the recommended Flutter extension. Then use
**Run and Debug > Server + Flutter app**, or **Terminal > Run Task** to test and build. Only one server can
use port 3000 at a time.

## Put it online (Vercel)

```
cd server
npx vercel link
npx vercel env add GEMINI_API_KEY production --sensitive
npx vercel env add ACCESS_CODE production --sensitive
npx vercel env add NTFY_TOPIC production --sensitive      (optional, for phone alerts)
npx vercel --prod
npm run leak-scan -- https://your-app.vercel.app
```

`vercel link` can overwrite `.env.local`, so keep a copy of it. For alerts, install the free
[ntfy](https://ntfy.sh) app and subscribe to your topic. Anyone who knows the topic name can read the alerts,
so make it long and random. With a Claude key, also set a monthly spend limit in the Claude Console.

For an Android build, point the app at the live server:
`flutter build apk --dart-define=API_URL=https://your-app.vercel.app`

## Where things are

| Path | What it does |
|---|---|
| `app/lib/app_state.dart` | Decks, study order, mastered cards: all the logic behind the screens |
| `app/lib/screens/` | Study, Card List, Decks, and the New deck dialog |
| `app/lib/data/` | Talking to the server, saving decks, sample decks, and the offline card maker |
| `app/tool/make_icons.dart` | Draws the app icons |
| `server/api/generate.js` | The one endpoint that makes decks |
| `server/lib/access.js` | The access code check |
| `server/lib/alert.js` | The phone alert |
| `server/lib/source.js` | Reads PDFs and checks sizes. Scans go to the AI as page images |
| `server/lib/generate.js` | The prompt, and the schema that every reply must match |
| `server/lib/providers/` | The code for each AI. Add a file here to support another one |

## Tests

`npm test` in `server/`, and `flutter test` in `app/`. Neither one needs a key or costs anything.
