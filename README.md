<h1 align="center">
  <picture>
    <source media="(max-width: 540px)" srcset="assets/post-en.webp">
    <img alt="Skydive Guard" src="assets/cover-en.webp" width="100%">
  </picture>
</h1>

**Forgot to stop Skydive? Guard can help you stay within your plan’s limits and save credits.** Set a time limit in the Mac menu bar. When it expires, Guard asks Skydive to quit. Your browser, documents and other apps stay open.

[🇷🇺 Описание на русском](README.ru.md) · **[Download for Mac · 2.0 beta 6](https://github.com/balitest777-lab/skydive-guard/releases/tag/v2.0.0-beta.6)** · [Setup guide](docs/Guide-EN.txt)

**Apple Silicon · macOS 26 or later · Requires Skydive in ChatGPT for Mac**

## How Guard can save credits

[OpenAI explains](https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac) that background listening counts toward your plan’s usage limit even when you’re silent. Clicking × only minimizes Skydive. If you continue using credits after reaching your limit, OpenAI bills by the second.

Suppose you step away just as Skydive starts listening. If Guard ends the session after **3 minutes** and you return after 10, you avoid **7 minutes of background listening**. Need more time? With voice commands enabled, say **“Add ten seconds.”**

<p>
  <img src="assets/timer-en-dark.png" alt="Guard waiting for a task with a three-minute limit" width="47%">
  <img src="assets/stats-en.png" alt="Monthly usage chart showing sample session times" width="47%">
</p>

*Timer and monthly stats with sample data. Guard tracks elapsed time. It cannot measure tokens, credits or exact savings.*

## Get started

[Quick start](docs/Quickstart.md) · [Русская памятка](docs/Quickstart.ru.md)

1. [Open the beta release](https://github.com/balitest777-lab/skydive-guard/releases/tag/v2.0.0-beta.6) and download **Skydive-Guard-2.0-beta6-arm64.dmg**. This beta is signed locally and hasn’t been notarized by Apple. Read the [installation guide](docs/Guide-EN.txt) and [Apple’s guidance](https://support.apple.com/en-us/102445) before opening it.
2. Drag **Skydive Guard** to **Applications**, eject the disk image and open Guard. Choose **EN**, select your limit and click **Enable timer**. Click **Hide** to leave just the shield in the menu bar.
3. Open Skydive in ChatGPT. The default timer starts when Skydive listens. For a typed task, enable **Skydive status** in Guard or click **Start timer**. Check the countdown in the menu bar.

OpenAI starts counting usage when you type or Skydive starts listening. Guard waits until it detects that Skydive is listening or working on a task. You can also start the timer manually. Its session times may differ from the usage that OpenAI reports.

The timer works without custom instructions or an API key. It keeps counting during pauses. **Guard asks Skydive to quit when time runs out, even if the task is unfinished.** Click the countdown and choose **+1 min** to extend the session. If Skydive stops responding, it may stay open.

## Optional features

| What you want | What to do |
| --- | --- |
| Extend a task hands-free | Enable **Voice commands** and allow microphone access. With Skydive closed, choose **Voice → Test voice** and say “Add ten seconds.” Skydive may hear you too if its microphone is on. |
| Quit after a completed task | Select **Auto-quit → Copy rule**. In ChatGPT, go to **Settings → Skydive → Custom instructions → Edit**. Paste the [rule](docs/Rule-EN.txt) once, keeping your own instructions. Ask Skydive to save important results before quitting. |
| Stop waiting for a reply | When **Skydive status** is on, Guard starts a 10-second countdown if it sees **WAITING FOR REPLY**. An empty input field may mean a page is still loading, so quitting on an empty field is off by default. |
| Review time spent | Open **Stats** and choose a week, month or date range. The session log shows how each session ended. |

Early exit depends on Skydive following the rule or Guard seeing a status. Skydive presses the keyboard shortcut itself. Remove the paragraph about the shortcut if you disable Guard or another app uses the same keys.

<details>
<summary>See voice commands and the optional auto-quit rule</summary>

<p>
  <img src="assets/voice-en.png" width="47%" alt="Available English voice commands">
  <img src="assets/rule-en.png" width="47%" alt="Auto-quit settings and the Copy rule button">
</p>

</details>

## Build and test

With the macOS 26 SDK and Swift installed, run these commands from the project folder.

```sh
./scripts/test.sh
./scripts/build.sh
```

The app is written to `build/Skydive Guard.app`. [Development guide](docs/Development.en.md) · [About Guard](docs/About-EN.txt) · [Changes](CHANGELOG.md)

## Privacy and feedback

Guard stores usage statistics on your Mac. It does not save audio, screenshots or task text. Voice recognition runs locally. To detect typed tasks automatically, Guard needs permission to read the Skydive interface through macOS Accessibility. You can start the timer manually without granting this permission.

**Skydive Guard is an independent project by Sapphire.** Skydive is made by OpenAI. OpenAI does not sponsor or endorse Guard.

[Report a bug](https://github.com/balitest777-lab/skydive-guard/issues/new?template=problem.md) or [contact @a.i_news_24 on Instagram](https://www.instagram.com/a.i_news_24/). Include your macOS and Guard versions. Leave out personal information and task contents.

If Guard helped you, give the project a **★ Star** on GitHub.
