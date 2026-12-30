<p align="center">
  <a href="https://github.com/rio576576/morphie">
    <picture>
      <source media="(min-width: 641px) and (prefers-color-scheme: dark)" srcset="assets/readme/hero-dark.webp">
      <source media="(prefers-color-scheme: dark)" srcset="assets/readme/hero-phone-dark.webp">
      <source media="(max-width: 640px)" srcset="assets/readme/hero-phone-light.webp">
      <img src="assets/readme/hero-light.webp" width="100%" alt="Morphie. Your music, in full quality.">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/rio576576/morphie/releases/latest">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/readme/download-dark.webp">
      <img src="assets/readme/download-light.webp" height="46" alt="Download the latest release">
    </picture>
  </a>
  <a href="https://github.com/rio576576/morphie">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/readme/website-dark.webp">
      <img src="assets/readme/website-light.webp" height="46" alt="Repository">
    </picture>
  </a>
</p>

<p align="center">
  <picture>
    <source media="(min-width: 641px) and (prefers-color-scheme: dark)" srcset="assets/readme/player-dark.webp">
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/player-phone-dark.webp">
    <source media="(max-width: 640px)" srcset="assets/readme/player-phone-light.webp">
    <img src="assets/readme/player-light.webp" width="100%" alt="The player wears your cover. AutoMix finds the beat and blends one song into the next. Lyrics word by word, with translation and romanization.">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(min-width: 641px) and (prefers-color-scheme: dark)" srcset="assets/readme/sound-dark.webp">
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/sound-phone-dark.webp">
    <source media="(max-width: 640px)" srcset="assets/readme/sound-phone-light.webp">
    <img src="assets/readme/sound-light.webp" width="100%" alt="Bit-perfect, straight to your USB DAC, with native DSD. Tuned to your headphones, with AutoEq for thousands of models.">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(min-width: 641px) and (prefers-color-scheme: dark)" srcset="assets/readme/library-dark.webp">
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/library-phone-dark.webp">
    <source media="(max-width: 640px)" srcset="assets/readme/library-phone-light.webp">
    <img src="assets/readme/library-light.webp" width="100%" alt="One library, wherever your music lives: folders on your phone, a NAS or a Subsonic server. Find duplicates, fix tags, copy songs to a player.">
  </picture>
</p>

On a computer? Get [Morphie Desktop](https://github.com/rio576576/morphie/releases/latest) for macOS, Windows, and Linux.

## Questions

<details>
<summary><b>Library and other devices</b></summary>

#### Can I play music I already have?

Yes. Add your music folders under **Settings > Local Library**. The app scans them, merges them into the Library tab, and plays everything in the built-in player. It can also point out duplicates.

#### Can I copy music to a portable player or an SD card?

On desktop, mount the player or card. On Android, connect it over USB OTG or insert the card. Select local songs in Library or open an album or playlist, choose **Transfer to device**, then pick a writable folder on the player. You can pick its existing `Music` folder directly.

Morphie groups songs by artist and album under `Music`. Keep the original format or convert the copies to MP3, AAC, or FLAC. The **Player** preset controls how Morphie saves playlists and any available artwork.

| Player | Playlist location | Album artwork |
| --- | --- | --- |
| Rockbox | M3U8 in `Music` with shorter file and folder names | `cover.jpg` |
| Sony Walkman NW-A306 | M3U in `Music` | A JPEG named after the album folder |
| FiiO X5 II | M3U8 in the folder you pick. Choose the card root when available. | `cover.jpg` |
| Other player | M3U8 in `Music` | No separate image |

For a complete album or playlist, enable the playlist switch to keep the playing order. The playlist uses relative paths. Transferring again skips identical files at the destination, keeps both copies when contents differ, and updates the playlist Morphie created for that collection. Songs removed from the playlist stay on the player.

#### Can I play music from my NAS or home server?

Yes. Open **Settings > Network storage** and connect to an SMB, WebDAV, HTTP / HTTPS, or Subsonic / OpenSubsonic server. Sign-in details are stored securely on your device. Subsonic supports browsing artists and albums, searching, streaming, and syncing the server catalogue to Library on mobile and desktop. Choose salted-token, password, or API-key authentication to match your server, and approve its certificate fingerprint if it uses a private HTTPS certificate. Subsonic is a read-only source; network folders require SMB or WebDAV.

#### Can a DLNA TV browse the music on my phone?

Yes. On Android, open **Settings > Morphie on other devices** and turn on **DLNA / UPnP media server**. Connect your TV to the same Wi-Fi network, open **Local network** in VLC, and select **Morphie**. Browse by song, album, or artist. Morphie sends the original files, so the TV needs to support their audio format.

Only use this on trusted Wi-Fi. Anyone on the same subnet can browse and copy the shared songs without a password. Sharing is off by default and stops when you change networks. You can also stop it from the notification or the same switch in Settings.

To choose songs from the phone instead, open **Audio output** in the player and select **Other TVs and speakers**.

#### Can I use Morphie on Android TV or Google TV?

Install the Android APK on an ARM TV device. Morphie appears in the TV launcher and opens in landscape with a persistent sidebar and larger controls. Both Material and Cupertino styles support the remote: use the D-pad to move focus, OK to open or activate an item, and Back to close the current page. Playback keys control play, pause, previous, and next. On a focused seek or volume slider, Left and Right adjust its value; Up and Down leave the slider.

Keep the default app folder during TV setup if there is no system folder picker. It is stored in the app's own storage, so setup needs no shared-storage permission. Network storage can provide music from a NAS.

#### Where are my listening statistics stored?

Only on your device. Listening statistics and Rewind record plays from the built-in player; pauses, buffering, and seeking add no listening time, and a play counts after 30 seconds.

</details>

<details>
<summary><b>Sound and lyrics</b></summary>

#### Why doesn't the equalizer change the sound?

Bit-perfect, Direct USB, and exclusive Hi-Res outputs bypass the equalizer so the audio reaches your DAC untouched. Turn bit-perfect output off to use the equalizer. External players also apply their own effects instead. The equalizer lives in **Settings > Playback** and in the Now Playing menu.

#### How do I get bit-perfect playback on a USB DAC?

Turn on **Hi-res and bit-perfect audio** under **Settings > Playback**, then choose the direct USB driver or AAudio exclusive mode. Without either, Android USB output needs Android 14 or later. On Direct USB, the phone's volume buttons adjust the DAC when it supports hardware volume and Android sends the keys to Morphie. For fixed-volume output, use the DAC or amplifier's own control. Lower the volume before you press play.

#### Where do the lyrics come from?

From the providers in **Settings > Lyrics > Lyrics Provider Priority**, tried top to bottom until one has the song. Lyrics already embedded in a file always come first. If a file has none, tap **Search online** on the player's lyrics page.

</details>

<details>
<summary><b>Installing and safety</b></summary>

#### Is this app safe?

Morphie is open source, so its code and build workflows can be inspected directly in this repository.

#### Can I add Morphie to AltStore or SideStore?

Add the repository's `apps.json` source to receive updates directly within AltStore or SideStore:

```text
[https://raw.githubusercontent.com/rio576576/morphie/refs/heads/main/apps.json](https://raw.githubusercontent.com/rio576576/morphie/refs/heads/main/apps.json)