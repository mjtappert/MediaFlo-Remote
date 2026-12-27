// Sample data in the shape MediaFlo's remote API sends, shared by the tests and the screenshot renderer.


final sampleState = {
  'api': 1,
  'name': 'media-server',
  'version': '1.17.3',
  'platform': 'linux',
  'busy': false,
  'writing': false,
  'message': '',
  'automation': {'level': 'good', 'headline': 'Next look at 18:29', 'details': 'Last look at 18:24', 'words': 'x', 'enabled': true, 'paused': false, 'canRun': true, 'canPause': true},
  'looks': [
    {
      'key': '1', 'time': '18:24', 'summary': 'Automation: 2 set aside earlier.', 'level': 'orange', 'running': false,
      'files': [
        {'path': '/tv/a.mp4', 'name': 'a.mp4', 'level': 'orange', 'status': 'Set aside', 'why': 'No episode', 'canTryNow': false},
      ],
    },
  ],
  'items': [
    {'id': '/tv/a.mp4', 'name': 'a.mp4', 'newName': 'A - S01E01.mp4', 'level': 'ready', 'state': 'ready', 'status': 'Ready', 'group': 'ready', 'matched': true, 'score': 92, 'locked': false},
  ],
  'plugins': [
    {'key': '/plugins/subtext', 'title': 'Subtext', 'detail': 'Reading', 'busy': true, 'value': 0.61, 'paused': false, 'status': 'Reading', 'file': 'Firefly.S01E02.mkv', 'canPause': true, 'canResume': false, 'canStop': true},
  ],
  'panels': [
    {
      'id': 'subtext', 'name': 'Subtext', 'icon': 'plugin-subtext', 'color': '#fff', 'open': true, 'remote': true,
      'activity': ['/plugins/subtext', 'subtext'], 'summary': 'Reading subtitles',
      'items': [{'id': 'f2', 'title': 'Firefly.S01E02.mkv', 'detail': 'English (PGS)', 'status': '', 'level': 'muted', 'progress': -1}],
      'settings': [
        {'key': 'saveTo', 'type': 'choice', 'label': 'Save subtitles to', 'note': '', 'enabled': true, 'value': 'beside', 'options': [{'value': 'beside', 'label': 'Beside each video'}]},
        {'key': 'overwrite', 'type': 'switch', 'label': 'Replace', 'note': '', 'enabled': true, 'value': true},
        {'key': 'n', 'type': 'number', 'label': 'N', 'note': '', 'enabled': true, 'value': 3, 'minimum': 1, 'maximum': 9, 'suffix': ''},
      ],
      'actions': [
        {'key': 'start', 'label': 'Read subtitles', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
        {'key': 'add', 'label': 'Add files', 'icon': 'add', 'note': '', 'enabled': true, 'primary': true, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': ['mkv'], 'items': false},
      ],
    },
  ],
  'places': [
    {'name': 'Home', 'path': r'C:\Users\Marc'},
    {'name': 'Downloads', 'path': r'C:\Users\Marc\Downloads'},
    {'name': 'Videos', 'path': r'D:\Videos'},
    {'name': 'Incoming TV', 'path': r'D:\Media\Incoming\TV'},
    {'name': 'Incoming Movies', 'path': r'D:\Media\Incoming\Movies'},
    {'name': 'Kids', 'path': r'E:\Kids'},
    {'name': 'Torrents', 'path': r'E:\Torrents\Complete'},
    {'name': 'C:/', 'path': 'C:/'},
    {'name': 'D:/', 'path': 'D:/'},
    {'name': 'E:/', 'path': 'E:/'},
    {'name': 'F:/', 'path': 'F:/'},
    {'name': 'G:/', 'path': 'G:/'},
  ],
};


/// A busier computer, for screenshots: Subtext reading subtitles, files set aside, a mixed file list.
final sampleStateRich = () {
  Map<String, Object?> file(String name, String status, String level, String why, {bool tryNow = false}) =>
      {'path': '/downloads/$name', 'name': name, 'level': level, 'status': status, 'why': why, 'canTryNow': tryNow};
  Map<String, Object?> item(String name, String newName, String status, String level, int score, {bool matched = true}) => {
        'id': '/downloads/$name', 'name': name, 'newName': newName, 'level': level, 'state': status, 'status': status,
        'group': level, 'matched': matched, 'score': score, 'locked': false, 'source': matched ? 'TMDB' : '',
      };
  return <String, Object?>{
    ...sampleState,
    'version': '1.17.3',
    'name': 'Media server',
    'message': 'Automation is looking for new files…',
    'automation': {
      'level': 'good', 'headline': 'Next look at 18:29', 'details': 'Last look at 18:24: Automation: 2 set aside earlier.',
      'words': '', 'enabled': true, 'paused': false, 'canRun': true, 'canPause': true,
    },
    'looks': [
      {
        'key': '1', 'time': '18:24', 'summary': 'Automation: 2 set aside earlier.', 'level': 'orange', 'running': false,
        'files': [
          file('Portrait Artist of The Year_S05E12_Episode 12.mp4', 'Set aside', 'orange',
              'Set aside at 15:08: TMDB has no episode S05E12 for Portrait Artist of the Year (2013).'),
          file('Portrait Artist of The Year_S06E12_Celebrity Special.mp4', 'Set aside', 'orange',
              'Set aside at 15:08: TMDB has no episode S06E12 for Portrait Artist of the Year (2013).'),
          file('Bluey.S03E04.mkv', 'Waiting', 'info', 'Changed 2 minutes ago. Waits until it has not changed for 5 minutes.', tryNow: true),
        ],
      },
      {
        'key': '2', 'time': '18:09', 'summary': 'Automation: applied 3 files.', 'level': 'ready', 'running': false,
        'files': [file('Dune (2021).mp4', 'Applied', 'ready', 'Moved to Movies/Main/Dune (2021).')],
      },
    ],
    'items': [
      item('Firefly.S01E02.mkv', 'Firefly - S01E02 - The Train Job.mkv', 'Matched', 'ready', 96),
      item('Firefly.S01E03.mkv', 'Firefly - S01E03 - Bushwhacked.mkv', 'Matched', 'ready', 94),
      item('3 Body Problem - Red Coast.mp4', '3 Body Problem - S01E01 - Countdown.mp4', 'Needs review', 'orange', 78),
      item('movie_final_v2.mp4', 'movie_final_v2.mp4', 'Not matched', 'muted', 0, matched: false),
      item('Dune.2021.2160p.mkv', 'Dune (2021).mkv', 'Replaces a file', 'red', 91),
    ],
    'plugins': [
      {
        'key': '/plugins/subtext', 'title': 'Subtext', 'detail': 'Reading English subtitles in Firefly.S01E02.mkv · 45%',
        'busy': true, 'value': 0.45, 'paused': false, 'status': 'Reading English subtitles in Firefly.S01E02.mkv · 45%',
        'file': 'Firefly.S01E02.mkv', 'canPause': false, 'canResume': false, 'canStop': true,
      },
    ],
    'panels': [
      {
        'id': 'subtext', 'name': 'Subtext', 'icon': 'plugin-subtext', 'color': '#ea6a1f', 'open': true, 'remote': true,
        'activity': ['/plugins/subtext', 'subtext'], 'summary': '3 videos · 4 tracks to read',
        'items': [
          {'id': '/videos/Firefly.S01E02.mkv', 'title': 'Firefly.S01E02.mkv', 'detail': 'English (PGS) · French (PGS)', 'status': 'Reading', 'level': 'info', 'progress': 0.45},
          {'id': '/videos/Firefly.S01E03.mkv', 'title': 'Firefly.S01E03.mkv', 'detail': 'English (PGS)', 'status': 'Waiting', 'level': 'muted', 'progress': -1},
          {'id': '/videos/Serenity (2005).mkv', 'title': 'Serenity (2005).mkv', 'detail': 'English (PGS) · English SDH (PGS)', 'status': 'Done', 'level': 'good', 'progress': 1},
        ],
        'settings': [
          {'key': 'language.eng', 'type': 'switch', 'label': 'Read English', 'note': '3 tracks across the queue', 'enabled': false, 'value': true},
          {'key': 'language.fre', 'type': 'switch', 'label': 'Read French', 'note': '1 track across the queue', 'enabled': false, 'value': true},
          {'key': 'saveTo', 'type': 'choice', 'label': 'Save subtitles to', 'note': '', 'enabled': true, 'value': 'beside',
           'options': [{'value': 'folder', 'label': 'A folder'}, {'value': 'beside', 'label': 'Beside each video'}]},
          {'key': 'captionsTag', 'type': 'choice', 'label': 'CC and SDH subtitles', 'note': '', 'enabled': true, 'value': 'mediaflo',
           'options': [{'value': 'mediaflo', 'label': 'Follow MediaFlo'}, {'value': 'on', 'label': 'Add .cc when the track is marked'}, {'value': 'off', 'label': "Don't add .cc"}]},
          {'key': 'overwrite', 'type': 'switch', 'label': 'Replace subtitle files already there', 'note': '', 'enabled': true, 'value': false},
        ],
        'actions': [
          {'key': 'add', 'label': 'Add videos', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': ['mkv', 'mp4', 'm4v', 'm2ts'], 'items': false},
          {'key': 'addFolder', 'label': 'Add folder', 'icon': '', 'note': 'A Blu-ray folder, or a folder of videos', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': 'folder', 'extensions': [], 'items': false},
          {'key': 'start', 'label': 'Read subtitles', 'icon': '', 'note': '', 'enabled': false, 'primary': true, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'remove', 'label': 'Remove', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': true},
          {'key': 'clear', 'label': 'Clear', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': "Remove every video from Subtext's list? No files are deleted.", 'pick': '', 'extensions': [], 'items': false},
        ],
      },
      {
        'id': 'courier', 'name': 'Courier', 'icon': 'server', 'color': '#7e47d8', 'open': true, 'remote': true,
        'activity': ['/plugins/courier', 'courier'], 'summary': 'No transfers · Home', 'items': [],
        'settings': [
          {'key': 'connection', 'type': 'choice', 'label': 'Connection', 'note': 'The server that files sent from here go to',
           'enabled': true, 'value': 'p1', 'options': [{'value': 'p1', 'label': 'Home'}, {'value': 'p2', 'label': 'Office'}]},
          {'key': 'folder', 'type': 'folder', 'label': 'Upload folder', 'note': '', 'enabled': true, 'value': '/srv/media',
           'placeholder': 'The home folder', 'browse': true,
           'listing': {'path': '/srv/media', 'parent': '/srv', 'more': false, 'loading': false, 'problem': '',
                       'folders': [{'name': 'Movies', 'path': '/srv/media/Movies'}, {'name': 'Music', 'path': '/srv/media/Music'},
                                   {'name': 'TV', 'path': '/srv/media/TV'}]}},
        ],
        'actions': [
          {'key': 'send', 'label': 'Send files', 'icon': '', 'note': 'Upload files from this computer to the upload folder', 'enabled': true,
           'primary': true, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': [], 'items': false},
        ],
      },
      {
        'id': 'animematch', 'name': 'AniMatch', 'icon': 'plugin-animematch', 'color': '#e9407a', 'open': false, 'remote': false,
        'activity': ['/plugins/animematch', 'animematch'], 'summary': '', 'items': [], 'settings': [], 'actions': [],
      },
    ],
  };
}();

/// What browsing a folder there answers.
final sampleListing = {
  'ok': true,
  'message': '',
  'listing': {
    'path': '/home/me/Videos',
    'parent': '/home/me',
    'folders': [
      {'name': 'Extras', 'path': '/home/me/Videos/Extras'},
      {'name': 'Season 1', 'path': '/home/me/Videos/Season 1'},
    ],
    'files': [
      {'name': 'Firefly.S01E04.mkv', 'path': '/home/me/Videos/Firefly.S01E04.mkv', 'size': 4187593113},
      {'name': 'Serenity (2005).mkv', 'path': '/home/me/Videos/Serenity (2005).mkv', 'size': 23865470566},
    ],
    'more': false,
  },
};

/// A poster as MediaFlo sends it: a small JPEG data URI.
const samplePoster = 'data:image/jpeg;base64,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';

/// A wide episode still, as TMDB gives for a TV episode's artwork.
const sampleStill = 'data:image/jpeg;base64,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';

/// What file_details answers for a matched episode with a search open.
final sampleFileDetails = {
  'ok': true,
  'message': '',
  'details': {
    'id': '/downloads/Firefly.S01E02.mkv', 'name': 'Firefly.S01E02.mkv', 'folder': '/downloads', 'kind': 'tv',
    'query': 'Firefly', 'season': 1, 'episode': 2, 'sidecar': '', 'status': 'Matched', 'level': 'ready', 'locked': false,
    'editable': true, 'matched': true, 'score': 96, 'confidence': 'exact', 'source': 'TMDB', 'sourceKey': 'tmdb', 'sourceId': 1437,
    'link': 'https://www.themoviedb.org/tv/1437/season/1/episode/2', 'episodeOrder': '',
    'banner': {'level': 'ready', 'headline': 'Matched to TMDB · exact title · score 96', 'details': ''},
    'summaries': {'diff': 'Applying: renames · moves · writes 6 tags · saves 2 server images'},
    'card': {'title': 'Firefly · 2002', 'meta': 'S01E02 · The Train Job · 2002-09-20',
             'overview': 'Having fallen on hard times, the crew of Serenity agrees to rob a train for a crime lord.'},
    'newName': 'Firefly - S01E02 - The Train Job.mkv', 'target': '/media/TV Shows/Main/Firefly (2002)/Season 01/Firefly - S01E02 - The Train Job.mkv',
    'problem': '',
    'steps': [
      {'kind': 'move', 'text': 'Move to /media/TV Shows/Main/Firefly (2002)/Season 01/Firefly - S01E02 - The Train Job.mkv', 'level': ''},
      {'kind': 'tags', 'text': 'Update tags: Title, Release date, Description, Series, Season, Episode', 'level': ''},
      {'kind': 'artwork', 'text': 'Embed new artwork', 'level': ''},
      {'kind': 'subtitle', 'text': 'Rename subtitle Firefly.S01E02.en.srt to Firefly - S01E02 - The Train Job.en.srt', 'level': ''},
    ],
    'summary': 'Move · 6 tags · Artwork · 1 subtitle',
    'poster': samplePoster,
    'frame': {'available': true, 'running': false},
    'serverArt': [
      {'key': 'show', 'name': 'Show poster', 'on': true, 'servers': 'Plex', 'purpose': '', 'where': 'Firefly (2002)/poster.jpg'},
      {'key': 'season', 'name': 'Season 1 poster', 'on': true, 'servers': 'Plex', 'purpose': '', 'where': 'Season 01/Season01.jpg'},
      {'key': 'background', 'name': 'Background', 'on': false, 'servers': 'Plex, Jellyfin, Kodi', 'purpose': '', 'where': 'Firefly (2002)/fanart.jpg'},
      {'key': 'logo', 'name': 'Clear logo', 'on': false, 'servers': 'Plex, Jellyfin, Kodi', 'purpose': '', 'where': 'Firefly (2002)/clearlogo.png'},
    ],
    'fields': [
      {'key': 'title', 'label': 'Title', 'value': 'The Train Job', 'existing': 'Firefly.S01E02', 'changed': true, 'locked': false},
      {'key': 'date', 'label': 'Release date', 'value': '2002-09-20', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'description', 'label': 'Description', 'value': 'Having fallen on hard times, the crew of Serenity agrees to rob a train for a crime lord, only to find the cargo is medicine a whole town needs.', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'genre', 'label': 'Genres', 'value': 'Drama, Sci-Fi & Fantasy', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'content_rating', 'label': 'Content rating', 'value': 'TV-14', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'series', 'label': 'Series', 'value': 'Firefly', 'existing': 'Firefly', 'changed': false, 'locked': false},
      {'key': 'season', 'label': 'Season', 'value': '1', 'existing': '1', 'changed': false, 'locked': false},
      {'key': 'episode', 'label': 'Episode', 'value': '2', 'existing': '2', 'changed': false, 'locked': false},
      {'key': 'episode_id', 'label': 'Episode ID', 'value': 'S01E02', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'network', 'label': 'Network', 'value': 'FOX', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'directors', 'label': 'Directors', 'value': 'Joss Whedon', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'cast', 'label': 'Cast', 'value': 'Nathan Fillion, Gina Torres, Alan Tudyk, Morena Baccarin, Adam Baldwin, Jewel Staite, Sean Maher, Summer Glau, Ron Glass', 'existing': '', 'changed': true, 'locked': false},
      {'key': 'comment', 'label': 'Comment', 'value': '', 'existing': 'Ripped 2019', 'changed': false, 'locked': true},
    ],
    'artwork': {'choice': 'auto', 'locked': false, 'shows': 'new', 'source': 'TMDB', 'hasExisting': true, 'hasNew': true, 'image': sampleStill},
    'subtitles': [
      {'path': '/downloads/Firefly.S01E02.en.srt', 'name': 'Firefly.S01E02.en.srt', 'newName': 'Firefly - S01E02 - The Train Job.en.srt',
       'language': 'en', 'captions': false, 'forced': false, 'guessed': [], 'message': '', 'blocking': false, 'level': 'ready',
       'issues': [{'level': 'yellow', 'text': '2 overlapping cues'}]},
    ],
    'search': {'running': false, 'error': '', 'query': 'Firefly', 'results': [
      {'index': 0, 'title': 'Firefly', 'year': '2002', 'source': 'TMDB', 'score': 96, 'confidence': 'exact', 'episode': 'S01E02', 'poster': samplePoster,
       'overview': 'Five hundred years in the future, a renegade crew aboard a small spacecraft tries to survive.', 'reasons': []},
      {'index': 1, 'title': 'Firefly Lane', 'year': '2021', 'source': 'TMDB', 'score': 55, 'confidence': 'close', 'episode': 'S01E02',
       'overview': 'Two inseparable best friends share decades of ups and downs.', 'reasons': []},
    ]},
    'artworkOptions': {'running': false, 'error': '', 'options': [
      {'index': 0, 'thumbnail': '', 'width': 1920, 'height': 1080, 'language': 'en', 'source': 'TMDB'},
      {'index': 1, 'thumbnail': '', 'width': 1280, 'height': 720, 'language': '', 'source': 'TVmaze'},
      {'index': 2, 'thumbnail': '', 'width': 3840, 'height': 2160, 'language': 'en', 'source': 'TMDB'},
    ]},
  },
};

/// What files_review answers once two files have been searched.
final sampleReview = {
  'ok': true,
  'message': '',
  'review': {
    'running': false, 'done': 2, 'total': 2,
    'items': [
      {'id': '/downloads/3 Body Problem - Red Coast.mp4', 'name': '3 Body Problem - Red Coast.mp4', 'newName': '', 'kind': 'tv',
       'season': 1, 'episode': 1, 'query': '3 Body Problem', 'matched': true, 'score': 78, 'source': 'TMDB', 'running': false, 'error': '',
       'results': [
         {'index': 0, 'title': '3 Body Problem', 'year': '2024', 'source': 'TMDB', 'score': 92, 'episode': 'S01E01', 'poster': samplePoster,
          'overview': 'A fateful decision in 1960s China echoes across space and time.'},
         {'index': 1, 'title': 'Three-Body', 'year': '2023', 'source': 'TVmaze', 'score': 64, 'episode': 'S01E01', 'overview': ''},
       ]},
      {'id': '/downloads/movie_final_v2.mp4', 'name': 'movie_final_v2.mp4', 'newName': '', 'kind': 'movie', 'season': 0, 'episode': 0,
       'query': 'movie final v2', 'matched': false, 'score': 0, 'source': '', 'running': false, 'error': 'No matches found', 'results': []},
    ],
  },
};

/// What batch_rename_preview answers for two files with a counter pattern.
Map<String, Object?> sampleRenamePreview(Map<String, Object?> asked) {
  final items = (asked['items'] as List).cast<String>();
  final pattern = (asked['pattern'] as String?) ?? '';
  final rows = [
    for (final (index, id) in items.indexed)
      {
        'id': id,
        'original': id.split('/').last,
        'target': pattern.isEmpty ? '' : '${pattern.replaceAll(RegExp(r'<Inc Nr:\d+>'), (index + 2).toString().padLeft(2, '0'))}.mkv',
        'subtitles': index == 0 && pattern.isNotEmpty
            ? [{'from': 'Firefly.S01E02.en.srt', 'to': '${pattern.replaceAll(RegExp(r'<Inc Nr:\d+>'), '02')}.en.srt'}]
            : [],
      },
  ];
  return {
    'ok': true,
    'message': '',
    'preview': {
      'ready': pattern.isNotEmpty, 'problem': pattern.isEmpty ? 'Enter a filename pattern.' : '', 'rows': rows, 'subtitles': true,
      'suggestion': {'pattern': 'Firefly - S01E<Inc Nr:02>', 'start': 2},
    },
  };
}

/// What file_frame answers once the preview at 21:14 is in.
final sampleFrame = {
  'ok': true,
  'message': '',
  'frame': {'duration': 2652.4, 'seconds': 1274, 'preview': sampleStill, 'running': false, 'error': ''},
};

/// What apply answers when a file would replace one already there (MediaFlo 1.18.2 and later).
final sampleApplyConfirm = {
  'ok': false,
  'message': 'Apply 1 file on Media server? It replaces what is already there:\nFirefly.S01E02.mkv replaces Firefly - S01E02 - The Train Job.mkv',
  'confirm': {
    'title': 'Replace files?',
    'files': ['Firefly.S01E02.mkv replaces Firefly - S01E02 - The Train Job.mkv'],
    'count': 1,
    'trash': true,
    'left': [],
    'note': 'Replaced files go to the trash there.',
  },
};
