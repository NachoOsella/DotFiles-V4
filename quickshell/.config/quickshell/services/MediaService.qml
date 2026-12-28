pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // Players with useful metadata, Spotify first.
    readonly property list<var> players: Mpris.players.values
        .filter(candidate => candidate.trackTitle.length > 0 || candidate.trackArtist.length > 0)
        .sort((first, second) => Number(isSpotifyPlayer(second)) - Number(isSpotifyPlayer(first)))
    // Temporary pick from the media popup switcher; cleared when the popup closes.
    property var preferredPlayer: null
    readonly property var player: selectPlayer()
    readonly property bool available: player !== null && (player.trackTitle.length > 0 || player.trackArtist.length > 0)
    readonly property bool playing: available && player.isPlaying
    readonly property string title: available ? singleLine(player.trackTitle) : ""
    readonly property string artist: available ? singleLine(player.trackArtist) : ""
    readonly property string album: available ? singleLine(player.trackAlbum) : ""
    readonly property string identity: player ? (player.identity || player.desktopEntry || "") : ""
    readonly property bool spotifyPlayer: player !== null && isSpotifyPlayer(player)
    readonly property string artUrl: available ? player.trackArtUrl : ""
    readonly property string icon: spotifyPlayer ? "" : "󰎈"
    // MPRIS does not push position updates, so it is polled once a second while something plays.
    property real position: 0
    readonly property real length: available && player.lengthSupported ? player.length : 0
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : -1

    // Browsers report whole posts as the title; line breaks would spill out of the single-line labels.
    function singleLine(text: string): string {
        return text.replace(/\s+/g, " ").trim();
    }

    function syncPosition(): void {
        position = player && player.positionSupported ? player.position : 0;
    }

    function formatTime(seconds: real): string {
        if (!Number.isFinite(seconds) || seconds < 0)
            return "-:--";
        const total = Math.floor(seconds);
        return Math.floor(total / 60) + ":" + String(total % 60).padStart(2, "0");
    }

    onPlayerChanged: syncPosition()

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.playing
        onTriggered: root.syncPosition()
    }

    Connections {
        target: root.player
        function onPositionChanged(): void { root.syncPosition(); }
        function onTrackChanged(): void { root.syncPosition(); }
    }

    function isSpotifyPlayer(candidate: var): bool {
        if (!candidate)
            return false;
        const playerIdentity = [candidate.identity, candidate.desktopEntry, candidate.dbusName]
            .filter(value => value)
            .join(" ")
            .toLowerCase();
        return ["spotify", "spotifast", "spotatui"].some(name => playerIdentity.includes(name));
    }

    function selectPlayer(): var {
        const currentPlayers = Mpris.players.values;
        if (preferredPlayer && currentPlayers.includes(preferredPlayer))
            return preferredPlayer;
        // Spotify wins over other players in the same state: playing Spotify, other playing, paused Spotify, anything.
        return players.find(candidate => candidate.isPlaying && isSpotifyPlayer(candidate))
            ?? players.find(candidate => candidate.isPlaying)
            ?? players.find(candidate => isSpotifyPlayer(candidate))
            ?? players[0]
            ?? null;
    }

    function toggle(): void {
        if (player && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next(): void {
        if (player && player.canGoNext)
            player.next();
    }

    function previous(): void {
        if (player && player.canGoPrevious)
            player.previous();
    }

    function toggleShuffle(): void {
        if (player && player.shuffleSupported)
            player.shuffle = !player.shuffle;
    }

    function cycleLoop(): void {
        if (!player || !player.loopSupported)
            return;
        player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
            : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
    }

    function seek(target: real): void {
        if (!player || !player.canSeek || !player.positionSupported)
            return;
        player.position = Math.max(0, Math.min(player.length, target));
        root.position = Math.max(0, Math.min(root.length, target));
    }
}
