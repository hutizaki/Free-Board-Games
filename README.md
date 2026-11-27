# Free Board Games

Free party games and score keepers that run in a browser:
<https://hutizaki.github.io/Free-Board-Games/>

| | what | where |
|---|---|---|
| Odd One Out | party game | `src/components/OddOneOut/` |
| Taboo | pass-and-play word game with a timer and full scoring | `src/components/Taboo/` |
| Dialed In | two-team dial guessing game, with importable card decks | `public/dialed-in/index.html` |
| Scrabble | score keeper | `src/components/OddOneOut/Scrabble/` |
| NERTZ | score keeper with history | `src/components/OddOneOut/NERTZ/` |

React 19 + Vite + Tailwind 4. Dialed In is a single self-contained HTML page
outside the router, so it can also be published or played on its own.

## Develop

```bash
npm install
npm run dev
```

Pushing to `main` builds and deploys to GitHub Pages (`.github/workflows/deploy.yml`).

## Mac app

`mac/` is a small native wrapper around the live site. It exists for one thing a
browser cannot do: real trackpad haptics. Games call
`window.webkit.messageHandlers.haptic.postMessage("notch")`, and the app plays the
matching `NSHapticFeedbackManager` pattern. Dialed In uses it for every notch the
line clicks through, the end stops, the target spin and the points award.

```bash
npm run mac
```

That builds `mac/build/Free Board Games.app` with the Swift compiler from Xcode's
command line tools and opens it. The app is signed ad hoc, so it runs on the Mac
that built it. Haptics are felt only while a finger is on a Force Touch trackpad.
