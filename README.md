<img src="assets/guard-icon.png" width="80" align="right" alt="Skydive Guard shield">

# Skydive Guard

**Left Skydive listening? Guard helps your plan’s allowance last longer and can save credits.** Set a time limit in the Mac menu bar. When it expires, Guard asks Skydive to quit. Your browser, documents and other apps stay open.

[🇷🇺 Описание на русском](README.ru.md) · **[Download for Mac · 2.0 beta 6](https://github.com/balitest777-lab/skydive-guard/releases/tag/v2.0.0-beta.6)** · [Setup guide](docs/Guide-EN.txt)

**Apple Silicon · macOS 26 or later · Requires Skydive in ChatGPT for Mac**

## How Guard can save credits

[OpenAI explains](https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac) that background listening counts toward your plan even when you’re silent. Clicking × only minimizes Skydive. If you continue on credits after reaching your limit, OpenAI bills by the second.

Suppose you step away just as Skydive starts listening. If Guard ends the session after **3 minutes** instead of leaving it listening for 10, you avoid **7 minutes of background listening**. Need more time? With voice commands enabled, say **“Add ten seconds”**.

<p>
  <img src="assets/timer-en-dark.png" alt="Guard waiting for a task with a three-minute limit" width="47%">
  <img src="assets/stats-en.png" alt="Monthly usage chart showing sample session times" width="47%">
</p>

*Timer and monthly stats with sample data. Guard tracks elapsed time. It cannot measure tokens, credits or exact savings.*

## Get started

[Quick start](docs/Quickstart.md) · [Русская памятка](docs/Quickstart.ru.md)

1. [Open the beta release](https://github.com/balitest777-lab/skydive-guard/releases/tag/v2.0.0-beta.6) and download **Skydive-Guard-2.0-beta6-arm64.dmg**. This beta is locally signed and has no Apple notarization. Read the [installation guide](docs/Guide-EN.txt) and [Apple’s guidance](https://support.apple.com/en-us/102445) before opening it.
2. Drag **Skydive Guard** to **Applications**, eject the disk image and open Guard. Choose **EN**, select your limit and click **Enable timer**. Click **Hide** to leave just the shield in the menu bar.
3. Open Skydive in ChatGPT. The default timer starts when Skydive listens. For a typed task, enable **Skydive status** in Guard or click **Start timer**. Check the countdown in the menu bar.

OpenAI starts counting usage when you type or Skydive starts listening. Guard waits for listening, a detected task or a manual start. Time in Guard can therefore differ from usage shown by OpenAI.

The timer needs no custom instructions or API key. Pauses count once the timer starts. **The limit can end unfinished work.** To add a minute, click the countdown and choose **+1 min**. Guard requests a normal quit. An unresponsive app may stay open.

## Optional features

| What you want | What to do |
| --- | --- |
| Extend a task hands-free | Enable **Voice commands** and allow the microphone. With Skydive closed, try **Voice → Test voice**. Say “Add ten seconds”. Skydive may hear you too if its microphone is on. |
| Quit after a completed task | Select **Auto-quit → Copy rule**. In ChatGPT, go to **Settings → Skydive → Custom instructions → Edit**. Paste the [rule](docs/Rule-EN.txt) once, keeping your own instructions. Ask Skydive to save important results before quitting. |
| Stop waiting for a reply | With **Skydive status** enabled, a visible **WAITING FOR REPLY** starts a 10-second countdown. An empty input can also mean a page is loading, so idle exit is off by default. |
| Review time spent | Open **Stats** and choose a week, month or date range. The session log shows how each session ended. |

Early exit depends on Skydive following the rule or Guard seeing a status. The registered shortcut in the rule is for Skydive to press. Remove that paragraph if you disable Guard or the shortcut is in use.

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

Guard stores usage statistics on your Mac. It does not save audio, screenshots or task text. Voice recognition runs locally. Automatic detection of typed tasks needs the optional macOS Accessibility permission to read Skydive’s interface.

**Skydive Guard is an independent project by Sapphire.** Skydive is made by OpenAI. OpenAI does not sponsor or endorse Guard.

[Report a bug](https://github.com/balitest777-lab/skydive-guard/issues/new?template=problem.md) or [contact @a.i_news_24 on Instagram](https://www.instagram.com/a.i_news_24/). Include your macOS and Guard versions. Leave out personal information and task contents.

If Guard helped you, give the project a **★ Star** on GitHub.
