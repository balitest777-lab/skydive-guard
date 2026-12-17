# Skydive Guard for Mac · Quick start

[Русский](Quickstart.ru.md) · [Full setup guide](Guide-EN.txt) · [About Guard](About-EN.txt) · [Download for Mac](https://github.com/balitest777-lab/skydive-guard/releases/tag/v2.0.0-beta.6)

**Guard helps your plan’s allowance last longer and can save credits.** If you step away, the timer asks Skydive to quit. [OpenAI explains](https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac) that listening in the background counts toward your allowance even in silence. Once you reach your limit, a session can continue on credits.

1. **Check compatibility.** You need an Apple Silicon Mac running macOS 26 or later and access to Skydive in ChatGPT for Mac. This beta is locally signed and has no Apple notarization. Read the setup guide and quit any older Guard and Guard Key apps before starting.
2. **Install Guard.** Drag it to Applications, eject the disk image and open the app. Choose **EN** and set your session length. Uncheck **Start at login** if you prefer starting Guard manually.
3. **Click Enable timer → Hide.** Open Skydive in ChatGPT. By default, the three-minute countdown starts when Skydive begins listening. For typed tasks, enable **Skydive status** or click **Start timer**. Pauses count. When time runs out, Guard requests a normal quit even if work is unfinished.
4. **Add time.** Click the countdown in the menu bar and choose **+1 min**. For voice commands, allow microphone access and install US English dictation in macOS. Say “Add ten seconds”. See **Voice** for other commands.
5. **To quit early after verifying a result**, choose **Auto-quit → Copy rule**. In ChatGPT, open **Settings → Skydive → Custom instructions → Edit**. Replace the old [Guard rule](Rule-EN.txt) and keep your other instructions. The main timer works without this step. Leave idle exit off to avoid interrupting a slow page load.
6. **Check Stats.** Pick a week, month or date range. Click a bar to see a single day. **Sessions** shows why each session ended. Choose a weekly or monthly log reset. Daily totals cover the current month and the previous twelve.

Guard tracks elapsed time. OpenAI can start counting usage as you type, before the timer starts. The chart cannot tell you exactly how many tokens you used or credits you saved.

Skydive is by OpenAI. Guard is an independent project by Sapphire. For bugs or feedback, [contact @a.i_news_24 on Instagram](https://www.instagram.com/a.i_news_24/).
