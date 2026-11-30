// Loading screen settings. This is the only file you need to change.
// After a change, restart the resource. Players see it the next time they join.

window.DPS_LOADING = {
    serverName: 'Del Perro Sands',

    // ---------- Background ----------
    // Pick ONE of these. The first one that is filled in is used:
    //   youtube  a YouTube video ID: the letters after "watch?v=" in the video's address
    //   video    a video file in this folder, for example 'intro.webm' (add it to fxmanifest.lua too)
    //   images   pictures in this folder, shown one after another
    // If none is set, or the video cannot play, the DPS background is shown instead.
    background: {
        // A YouTube video is streamed from the internet each time, and its owner can switch
        // that off. A video file ships with the resource and always plays. Leave youtube empty
        // to use the file.
        youtube: '',
        // The loading video. To use another clip, replace this one file and keep its name:
        // web/loading/loading.webm. A .webm in VP9, with no sound, that loops cleanly.
        // The file is not in the public repository. Put your own in the folder on your server.
        video: 'loading.webm',
        images: [],
        imageSeconds: 8,
        // How dark the layer over the background is, 0 to 1. Higher is easier to read on.
        dim: 0.45,
    },

    // ---------- Words ----------
    // Shown under the player's name. One is picked at random.
    greetings: [
        'Begin your new adventure.',
        'Discover your new city.',
        'Step into a world of new possibilities.',
    ],

    // Shown next to the progress bar, one after another.
    steps: ['Joining server', 'Preparing assets', 'Establishing connection'],

    // ---------- Panels ----------
    // Leave `lines` empty to hide a panel.
    news: {
        title: 'Updates',
        updated: '',
        lines: [],
    },

    info: {
        title: 'Server information',
        lines: [],
    },

    // Staff list. Leave it empty to hide it.
    //   { name = 'Name', role = 'Owner' }
    staff: [],

    // ---------- Links ----------
    // Buttons in the corner. Leave it empty to hide them.
    //   { label: 'Discord', url: 'https://discord.gg/your-invite' }
    links: [],

    // ---------- Music ----------
    // Sound files in this folder. Any .ogg or .mp3 here is picked up. Leave the list empty
    // for no music. Only use music you have the right to use, and credit it in the README.
    //   { file: 'song.ogg', title: 'Song' }
    // The title is shown on the loading screen, so it is the song's name only. Who made it
    // goes in the README, not on the screen.
    // The files are not in the public repository. A file that is listed but missing is
    // skipped, so the screen still works without them.
    music: [
        { file: 'athena.ogg', title: 'Athena' },
        { file: 'iridium.ogg', title: 'Iridium' },
        { file: 'white-tiger.ogg', title: 'White Tiger' },
        { file: 'aggressive-computer-gaming.ogg', title: 'Aggressive Computer Gaming' },
    ],
    musicVolume: 0.2,
};
