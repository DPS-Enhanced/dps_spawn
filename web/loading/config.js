// Loading screen settings. This is the only file you need to change.
// After a change, restart the resource. Players see it the next time they join.

window.DPS_LOADING = {
    serverName: 'Del Perro Sands',

    // ---------- Where the video, pictures and music are ----------
    // A pack of their own, so a change to dps_spawn does not make every player download the
    // video again. See "The loading video" in the README. Leave it empty ('') to keep the files
    // in this folder instead.
    mediaFrom: 'https://cfx-nui-dps_loading_media/',

    // ---------- Background ----------
    // Pick ONE of these. The first one that is filled in is used:
    //   youtube  a YouTube video ID: the letters after "watch?v=" in the video's address
    //   video    a video file in the media pack, for example 'intro.webm'
    //   images   pictures in the media pack, shown one after another
    // If none is set, or the video cannot play, the DPS background is shown instead.
    background: {
        // A YouTube video is streamed from the internet each time, and its owner can switch
        // that off. A video file always plays. Leave youtube empty to use the file.
        youtube: '',
        // The loading video. To use another clip, replace this one file in the media pack and
        // keep its name. A .webm in VP9, with no sound, that loops cleanly.
        // The file is not in the public repository. Put your own in the pack on your server.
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
    // Sound files in the media pack. Any .ogg or .mp3 there is picked up. Leave the list empty
    // for no music. Only use music you have the right to use, and credit it in the README.
    //   { file: 'song.ogg', title: 'Artist - Song' }
    // The title is shown on the loading screen as the song now playing. The fuller credit,
    // with links and licences, goes in the README. No other credit lines go on the screen.
    // The files are not in the public repository. A file that is listed but missing is
    // skipped, so the screen still works without them.
    music: [
        { file: 'athena.ogg', title: 'White Bat Audio - Athena' },
        { file: 'iridium.ogg', title: 'White Bat Audio - Iridium' },
        { file: 'white-tiger.ogg', title: 'White Bat Audio - White Tiger' },
        { file: 'aggressive-computer-gaming.ogg', title: 'Alex Productions - Aggressive Computer Gaming' },
    ],
    musicVolume: 0.2,
};
