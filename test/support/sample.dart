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
    {'key': '/plugins/spindle', 'title': 'Spindle', 'detail': 'Ripping', 'busy': true, 'value': 0.61, 'paused': false, 'status': 'Ripping', 'file': 'Title 00', 'canPause': true, 'canResume': false, 'canStop': true},
  ],
  'panels': [
    {
      'id': 'spindle', 'name': 'Spindle', 'icon': 'video', 'color': '#fff', 'open': true, 'remote': true,
      'activity': ['/plugins/spindle', 'spindle'], 'summary': 'Ripping THE_MATRIX',
      'items': [{'id': 't0', 'title': 'Title 00', 'detail': '1:50:12', 'status': '', 'level': 'muted', 'progress': -1}],
      'settings': [
        {'key': 'mode', 'type': 'choice', 'label': 'What to', 'note': '', 'enabled': true, 'value': 'titles', 'options': [{'value': 'titles', 'label': 'Rip titles'}]},
        {'key': 'eject', 'type': 'switch', 'label': 'Eject', 'note': '', 'enabled': true, 'value': true},
        {'key': 'n', 'type': 'number', 'label': 'N', 'note': '', 'enabled': true, 'value': 3, 'minimum': 1, 'maximum': 9, 'suffix': ''},
      ],
      'actions': [
        {'key': 'rip_main', 'label': 'Rip main feature', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
        {'key': 'add', 'label': 'Add files', 'icon': 'add', 'note': '', 'enabled': true, 'primary': true, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': ['mkv'], 'items': false},
      ],
    },
  ],
  'places': [
    {'name': 'Home', 'path': r'C:\Users\Marc'},
    {'name': 'Downloads', 'path': r'C:\Users\Marc\Downloads'},
    {'name': 'Rips', 'path': r'D:\Rips'},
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


/// A busier computer, for screenshots: a rip in progress, files set aside, a mixed file list.
final sampleStateRich = () {
  Map<String, Object?> file(String name, String status, String level, String why, {bool tryNow = false}) =>
      {'path': '/downloads/$name', 'name': name, 'level': level, 'status': status, 'why': why, 'canTryNow': tryNow};
  Map<String, Object?> item(String name, String newName, String status, String level, int score, {bool matched = true}) => {
        'id': '/downloads/$name', 'name': name, 'newName': newName, 'level': level, 'state': status, 'status': status,
        'group': level, 'matched': matched, 'score': score, 'locked': false,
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
        'key': '/plugins/spindle', 'title': 'Spindle', 'detail': 'Ripping THE_MATRIX, title 00, 61%, about 9 minutes left',
        'busy': true, 'value': 0.61, 'paused': false, 'status': 'Ripping THE_MATRIX, title 00, 61%, about 9 minutes left',
        'file': 'Title 00', 'canPause': true, 'canResume': false, 'canStop': true,
      },
    ],
    'panels': [
      {
        'id': 'spindle', 'name': 'Spindle', 'icon': 'plugin-spindle', 'color': '#64748b', 'open': true, 'remote': true,
        'activity': ['/plugins/spindle', 'spindle'], 'summary': 'Disc: THE_MATRIX',
        'items': [
          {'id': 't0', 'title': 'Title 00', 'detail': '1:50:12', 'status': 'Ripping', 'level': 'info', 'progress': 0.61},
          {'id': 't1', 'title': 'Title 01', 'detail': '1:51:12', 'status': '', 'level': 'muted', 'progress': -1},
          {'id': 't2', 'title': 'Title 02', 'detail': '1:52:12', 'status': '', 'level': 'muted', 'progress': -1},
        ],
        'settings': [
          {'key': 'mode', 'type': 'choice', 'label': 'What to rip', 'note': '', 'enabled': true, 'value': 'titles',
           'options': [{'value': 'titles', 'label': 'Rip titles'}, {'value': 'main', 'label': 'Main feature'}]},
          {'key': 'eject', 'type': 'switch', 'label': 'Eject the disc when done', 'note': '', 'enabled': true, 'value': true},
          {'key': 'copies', 'type': 'number', 'label': 'Parallel rips', 'note': 'More than one slows each.', 'enabled': true, 'value': 2, 'minimum': 1, 'maximum': 4, 'suffix': ''},
        ],
        'actions': [
          {'key': 'start', 'label': 'Start', 'icon': 'play', 'note': '', 'enabled': true, 'primary': true, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'rip_selected', 'label': 'Rip selected titles', 'icon': '', 'note': 'Choose titles first.', 'enabled': false, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': true},
          {'key': 'rip_main', 'label': 'Rip main feature', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'rip_all', 'label': 'Rip all titles', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'read', 'label': 'Read disc', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'drives', 'label': 'Look for drives', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
          {'key': 'add', 'label': 'Add ISO files', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': ['iso'], 'items': false},
          {'key': 'clear', 'label': 'Clear queue', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': true, 'confirm': 'Clear the queue there?', 'pick': '', 'extensions': [], 'items': false},
        ],
      },
      {
        'id': 'subtext', 'name': 'Subtext', 'icon': 'plugin-subtext', 'color': '#ea6a1f', 'open': true, 'remote': true,
        'activity': ['/plugins/subtext', 'subtext'], 'summary': 'Idle', 'items': [], 'settings': [], 'actions': [],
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
        'id': 'tme', 'name': 'TME', 'icon': 'plugin-tme', 'color': '#1fb85a', 'open': true, 'remote': true,
        'activity': ['/plugins/tme', 'tme'], 'summary': 'Idle', 'items': [], 'settings': [], 'actions': [],
      },
      {
        'id': 'animatch', 'name': 'AniMatch', 'icon': 'plugin-animatch', 'color': '#e9407a', 'open': false, 'remote': false,
        'activity': ['/plugins/animatch', 'animatch'], 'summary': '', 'items': [], 'settings': [], 'actions': [],
      },
    ],
  };
}();

/// What browsing a folder there answers.
final sampleListing = {
  'ok': true,
  'message': '',
  'listing': {
    'path': '/home/me/Rips',
    'parent': '/home/me',
    'folders': [
      {'name': 'Extras', 'path': '/home/me/Rips/Extras'},
      {'name': 'Season 1', 'path': '/home/me/Rips/Season 1'},
    ],
    'files': [
      {'name': 'THE_MATRIX.iso', 'path': '/home/me/Rips/THE_MATRIX.iso', 'size': 41875931136},
      {'name': 'BLADE_RUNNER.iso', 'path': '/home/me/Rips/BLADE_RUNNER.iso', 'size': 38654705664},
    ],
    'more': false,
  },
};
