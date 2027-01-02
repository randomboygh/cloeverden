# Privacy policy

Status: ACTIVE, version 3 (`Settings.PRIVACY_VERSION`). The text the player reads is the key
`[privacy_policy_text]` of `content/core/lang/` (English and Russian); this page says the same for whoever
reads the repository, and must change together with it. A change of what is collected raises
`PRIVACY_VERSION`: the consents are taken back and the player is asked again. How it works in the code:
[systems/logs.md](systems/logs.md). Version 2 (2026-12) added the report after a crash, version 3 (2026-12) how the player plays.

**Who.** The developer of Cloeverden. Contact: the project's page github.com/randomboygh/cloeverden.

**What the game always keeps.** For its own work and to sort out crashes the game keeps a technical log on the
device: what it does, its errors and how fast it runs (`user://journal/`, the last 3 runs), and while the game is
open also the player's actions in it (in memory only, gone when the game closes, but with «Help improve the game» below). It stays on the device and is
sent nowhere by itself. Without consent only the report after a crash shows it. In a browser the page keeps the last
lines of the log in its own store (`localStorage`) while the game is open, so that they outlive a page that dies.

**Analytics (opt-in).** Anonymous data: the device's model, the system and the browser, the graphics card, the
screen, the game's version, the language and the graphics settings, the frame rate and freezes, loading times,
errors and crashes, network delays and traffic, the log of the last run without details about the player. Not
included: the name, the world and the place in it, the server's address, the chat, anything the player writes.

**Help improve the game (opt-in, with analytics).** Detailed data: the world and the place in it (seed,
coordinates, camera, time, weather), the mods, all the settings, the log of the player's actions and the
server's answers for the last 10 minutes, the server's address, the game's and the server's messages (they may
hold players' names), the player's «Report a problem» marks with their words. The texts of the chat and of signs
are not kept. While the option is on the device also keeps, after the game is closed too, a summary of how the player
plays (what the time goes to, what they did and when first, what was refused, what they died of, the last visits; no
names) and their actions of the last 45 minutes (`user://play/`). The player sees the summary themselves in «How I
play». Turning the option off erases both.

**The report after a crash (no consent needed, the player sends it).** When the game closed by itself, or (only
with «Help improve the game» on) froze for longer than 5 seconds, it offers «Send a report». The window shows the whole report: the same anonymous data as in
analytics, and the player's own words if they wrote any. «Send» copies the report and opens a page of GitHub (GitHub,
Inc., USA). GitHub gets the game's version, the device, the error and the last lines of the log as soon as the page
opens. The rest the player pastes and posts, under their own GitHub account, and everyone can see it. Data on GitHub
are kept by its own rules.

**Why.** Only to find and fix errors and slowness and to make the game better. The data are not sold, not used
for advertising and not passed on by the developer to anyone else.

**How they leave the device.** Only by the player's own action: «Copy» puts the text into the clipboard, «Share»
opens the system's menu and the player chooses the recipient, «Send» in the report after a crash opens GitHub. What is
sent to the developer is used only to sort out the problem; what is posted in the open (on GitHub, for example)
everyone can see.

**How long.** The log on the device keeps the last 3 runs; older ones are removed by themselves. What the player
sends to the developer is kept until the problem is solved.

**Rights.** Consent is voluntary, nothing is ticked beforehand, refusing is as easy as agreeing, and it can be
taken back at any time in «Settings → Other → Privacy»; the game plays the same without it. The player can ask
the developer to delete what they sent. Removing the game or its data in the browser removes everything from
the device.

**Children.** Under 16 (or the age the player's country sets), these options are for turning on only with the
parents' permission.

**Changes.** If this policy changes, the options turn off and the game asks again. When a server collecting the
data comes, this policy will be updated and sending will be asked for apart.

Consent records: `Settings.consent` keeps when and by whom each consent was given or taken back (the player, or
the developer mode), saved with the policy's version. A consent given to an older version is kept as given to that one
until the player answers the question about the new one (`Settings.asks_again`).
