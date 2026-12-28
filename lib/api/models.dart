// Typed views of what MediaFlo's remote API sends (mediaflo/ui_remote.py, mediaflo/remote.py). The server's JSON is
// read leniently: a missing or oddly typed field gets a default, so a newer MediaFlo adding fields never breaks the app.

String _str(Object? v) => v == null ? '' : v.toString();
bool _bool(Object? v) => v == true;
num? _num(Object? v) => v is num ? v : null;
Map<String, dynamic> _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) make) =>
    v is List ? [for (final e in v) if (e is Map) make(Map<String, dynamic>.from(e))] : <T>[];

class RemoteState {
  RemoteState({
    required this.api,
    required this.name,
    required this.version,
    required this.platform,
    required this.busy,
    required this.writing,
    required this.message,
    required this.automation,
    required this.looks,
    required this.items,
    required this.plugins,
    required this.panels,
    required this.places,
    this.itemTotal = 0,
    this.theme = '',
    this.itemMatches = -1,
    this.palette = const {},
    this.pluginImages = false,
  });

  final int api;
  final String name;
  final String version;
  final String platform;
  final bool busy;
  final bool writing;
  final String message;
  final AutomationInfo automation;
  final List<Look> looks;
  final List<FileItem> items;
  final List<PluginActivity> plugins;
  final List<PluginPanel> panels;
  final List<Place> places;

  /// How many files are in the queue there; MediaFlo 1.18.3 and later list only the first few hundred in [items].
  final int itemTotal;

  /// How many files match the search and filter asked for; -1 from MediaFlo before 1.19.0, which does not filter.
  final int itemMatches;

  /// The colors MediaFlo's theme there is mixed from, {"background", "foreground", "accent"} as #rrggbb (MediaFlo 1.19.1),
  /// such as an Omarchy theme's; empty from earlier ones.
  final Map<String, String> palette;

  /// Whether this MediaFlo can send plugin posters and details pages (1.19.7 and later).
  final bool pluginImages;

  /// "light" or "dark", the theme MediaFlo uses there (MediaFlo 1.19.0 and later); "" when it does not say.
  final String theme;

  factory RemoteState.fromJson(Map<String, dynamic> j) => RemoteState(
        api: (_num(j['api']) ?? 0).toInt(),
        name: _str(j['name']),
        version: _str(j['version']),
        platform: _str(j['platform']),
        busy: _bool(j['busy']),
        writing: _bool(j['writing']),
        message: _str(j['message']),
        automation: AutomationInfo.fromJson(_map(j['automation'])),
        looks: _list(j['looks'], Look.fromJson),
        items: _list(j['items'], FileItem.fromJson),
        plugins: _list(j['plugins'], PluginActivity.fromJson),
        panels: _list(j['panels'], PluginPanel.fromJson),
        places: _list(j['places'], Place.fromJson),
        itemTotal: (_num(j['itemTotal']) ?? 0).toInt(),
        theme: _str(j['theme']),
        itemMatches: (_num(j['itemMatches']) ?? -1).toInt(),
        palette: {for (final entry in _map(j['palette']).entries) if (entry.value is String) entry.key: entry.value as String},
        pluginImages: _bool(j['pluginImages']),
      );
}

class AutomationInfo {
  AutomationInfo({
    required this.level,
    required this.headline,
    required this.details,
    required this.enabled,
    required this.paused,
    required this.canRun,
    required this.canPause,
  });

  final String level;
  final String headline;
  final String details;
  final bool enabled;
  final bool paused;
  final bool canRun;
  final bool canPause;

  factory AutomationInfo.fromJson(Map<String, dynamic> j) => AutomationInfo(
        level: _str(j['level']),
        headline: _str(j['headline']),
        details: _str(j['details']),
        enabled: _bool(j['enabled']),
        paused: _bool(j['paused']),
        canRun: _bool(j['canRun']),
        canPause: _bool(j['canPause']),
      );
}

class Look {
  Look({required this.key, required this.time, required this.summary, required this.level, required this.running, required this.files});

  final String key;
  final String time;
  final String summary;
  final String level;
  final bool running;
  final List<LookFile> files;

  factory Look.fromJson(Map<String, dynamic> j) => Look(
        key: _str(j['key']),
        time: _str(j['time']),
        summary: _str(j['summary']),
        level: _str(j['level']),
        running: _bool(j['running']),
        files: _list(j['files'], LookFile.fromJson),
      );
}

class LookFile {
  LookFile({required this.path, required this.name, required this.level, required this.status, required this.why, required this.canTryNow});

  final String path;
  final String name;
  final String level;
  final String status;
  final String why;
  final bool canTryNow;

  factory LookFile.fromJson(Map<String, dynamic> j) => LookFile(
        path: _str(j['path']),
        name: _str(j['name']),
        level: _str(j['level']),
        status: _str(j['status']),
        why: _str(j['why']),
        canTryNow: _bool(j['canTryNow']),
      );
}

class FileItem {
  FileItem({
    required this.id,
    required this.name,
    required this.newName,
    required this.level,
    required this.state,
    required this.status,
    required this.group,
    required this.matched,
    required this.score,
    required this.locked,
    this.source = '',
  });

  final String id;
  final String name;
  final String newName;
  final String level;
  final String state;
  final String status;
  final String group;
  final bool matched;
  final int score;
  final bool locked;

  /// Where the match came from, such as TMDB (MediaFlo 1.18.0 and later).
  final String source;

  factory FileItem.fromJson(Map<String, dynamic> j) => FileItem(
        id: _str(j['id']),
        name: _str(j['name']),
        newName: _str(j['newName']),
        level: _str(j['level']),
        state: _str(j['state']),
        status: _str(j['status']),
        group: _str(j['group']),
        matched: _bool(j['matched']),
        score: (_num(j['score']) ?? 0).round(),
        locked: _bool(j['locked']),
        source: _str(j['source']),
      );
}

/// What a plugin is doing now, as MediaFlo's progress pill shows it.
class PluginActivity {
  PluginActivity({
    required this.key,
    required this.title,
    required this.detail,
    required this.busy,
    required this.paused,
    required this.status,
    required this.file,
    required this.value,
    required this.canPause,
    required this.canResume,
    required this.canStop,
  });

  /// The plugin's folder; it names the plugin in pause, resume and stop requests.
  final String key;
  final String title;
  final String detail;
  final bool busy;
  final bool paused;
  final String status;
  final String file;

  /// Progress from 0 to 1, or null when the plugin gives none.
  final double? value;
  final bool canPause;
  final bool canResume;
  final bool canStop;

  factory PluginActivity.fromJson(Map<String, dynamic> j) {
    final v = _num(j['value']);
    return PluginActivity(
      key: _str(j['key']),
      title: _str(j['title']),
      detail: _str(j['detail']),
      busy: _bool(j['busy']),
      paused: _bool(j['paused']),
      status: _str(j['status']),
      file: _str(j['file']),
      value: v?.toDouble().clamp(0.0, 1.0),
      canPause: _bool(j['canPause']),
      canResume: _bool(j['canResume']),
      canStop: _bool(j['canStop']),
    );
  }
}

class Place {
  Place({required this.name, required this.path});
  final String name;
  final String path;
  factory Place.fromJson(Map<String, dynamic> j) => Place(name: _str(j['name']), path: _str(j['path']));
}

/// A plugin and what it lets other computers see and do (clean_panel in mediaflo/remote.py).
class PluginPanel {
  PluginPanel({
    required this.id,
    required this.name,
    required this.icon,
    required this.symbol,
    required this.color,
    required this.open,
    required this.remote,
    required this.activityKeys,
    required this.summary,
    required this.items,
    required this.settings,
    required this.actions,
    this.layout = 'list',
    this.details,
  });

  /// Names the plugin in start, action and setting requests.
  final String id;
  final String name;
  /// A MediaFlo icon name, or `plugin-<id>` for the plugin's own symbol.
  final String icon;

  /// The plugin's own symbol as an SVG document, when the other computer sends it.
  final String symbol;

  /// The plugin's brand color as `#rrggbb`, or empty.
  final String color;
  final bool open;
  final bool remote;

  /// The keys its [PluginActivity] rows may have; the first is the plugin's folder.
  final List<String> activityKeys;
  final String summary;
  final List<PanelItem> items;
  final List<PanelSetting> settings;
  final List<PanelAction> actions;

  /// "list" (default) or "posters" (MediaFlo 1.19.7 and later).
  final String layout;

  /// The page of the item last opened, when the other computer sends it with the panel.
  final PanelDetails? details;

  factory PluginPanel.fromJson(Map<String, dynamic> j) {
    final activity = j['activity'];
    return PluginPanel(
      id: _str(j['id']),
      name: _str(j['name']),
      icon: _str(j['icon']),
      symbol: _str(j['symbol']),
      color: RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(_str(j['color'])) ? _str(j['color']) : '',
      open: _bool(j['open']),
      remote: _bool(j['remote']),
      activityKeys: activity is List ? [for (final k in activity) _str(k)] : const [],
      summary: _str(j['summary']),
      items: _list(j['items'], PanelItem.fromJson),
      settings: _list(j['settings'], PanelSetting.fromJson),
      actions: _list(j['actions'], PanelAction.fromJson),
      layout: _str(j['layout']) == 'posters' ? 'posters' : 'list',
      details: j['details'] is Map ? PanelDetails.fromJson(_map(j['details'])) : null,
    );
  }
}

class PanelItem {
  PanelItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.status,
    required this.level,
    required this.progress,
    this.image = '',
    this.badge = '',
    this.percent = -1,
    this.opens = false,
  });

  /// A token naming the poster, to ask for with plugin_image; empty when there is none.
  final String image;

  /// Short text for the tile's corner, such as "4K HDR".
  final String badge;

  /// 0 to 100 for a ring on the tile, or -1 when there is none.
  final int percent;

  /// Whether the item has a details page (plugin_details).
  final bool opens;

  final String id;
  final String title;
  final String detail;
  final String status;
  final String level;

  /// 0 to 1, or -1 when there is none.
  final double progress;

  factory PanelItem.fromJson(Map<String, dynamic> j) => PanelItem(
        id: _str(j['id']),
        title: _str(j['title']),
        detail: _str(j['detail']),
        status: _str(j['status']),
        level: _str(j['level']),
        progress: (_num(j['progress']) ?? -1).toDouble(),
        image: _str(j['image']),
        badge: _str(j['badge']),
        percent: (_num(j['percent']) ?? -1).toInt(),
        opens: _bool(j['opens']),
      );
}

class DetailsBadge {
  DetailsBadge({required this.label, required this.level});
  final String label;
  final String level;
  factory DetailsBadge.fromJson(Map<String, dynamic> j) => DetailsBadge(label: _str(j['label']), level: _str(j['level']));
}

class DetailsFact {
  DetailsFact({required this.label, required this.value, required this.badge, required this.level});
  final String label;
  final String value;
  final String badge;
  final String level;
  factory DetailsFact.fromJson(Map<String, dynamic> j) =>
      DetailsFact(label: _str(j['label']), value: _str(j['value']), badge: _str(j['badge']), level: _str(j['level']));
}

class DetailsRow {
  DetailsRow({required this.id, required this.title, required this.detail, required this.status, required this.level});
  final String id;
  final String title;
  final String detail;
  final String status;
  final String level;
  factory DetailsRow.fromJson(Map<String, dynamic> j) => DetailsRow(
      id: _str(j['id']), title: _str(j['title']), detail: _str(j['detail']), status: _str(j['status']), level: _str(j['level']));
}

class DetailsSection {
  DetailsSection({required this.heading, required this.facts, required this.rows});
  final String heading;
  final List<DetailsFact> facts;
  final List<DetailsRow> rows;
  factory DetailsSection.fromJson(Map<String, dynamic> j) => DetailsSection(
        heading: _str(j['heading']),
        facts: _list(j['facts'], DetailsFact.fromJson),
        rows: _list(j['rows'], DetailsRow.fromJson),
      );
}

/// The page of one plugin item (MediaFlo 1.19.7 and later): poster and backdrop tokens, text, badges, sections, actions.
class PanelDetails {
  PanelDetails({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.backdrop,
    required this.text,
    required this.badges,
    required this.sections,
    required this.actions,
  });

  final String id;
  final String title;
  final String subtitle;
  final String image;
  final String backdrop;
  final String text;
  final List<DetailsBadge> badges;
  final List<DetailsSection> sections;
  final List<PanelAction> actions;

  factory PanelDetails.fromJson(Map<String, dynamic> j) => PanelDetails(
        id: _str(j['id']),
        title: _str(j['title']),
        subtitle: _str(j['subtitle']),
        image: _str(j['image']),
        backdrop: _str(j['backdrop']),
        text: _str(j['text']),
        badges: _list(j['badges'], DetailsBadge.fromJson),
        sections: _list(j['sections'], DetailsSection.fromJson),
        actions: _list(j['actions'], PanelAction.fromJson),
      );
}

enum SettingType { switchType, choice, number, text, folder }

class PanelOption {
  PanelOption(this.value, this.label);
  final String value;
  final String label;
}

class PanelSetting {
  PanelSetting({
    required this.key,
    required this.type,
    required this.label,
    required this.note,
    required this.enabled,
    required this.value,
    required this.options,
    required this.minimum,
    required this.maximum,
    required this.suffix,
    required this.placeholder,
    this.browse = false,
    this.listing,
  });

  final String key;
  final SettingType type;
  final String label;
  final String note;
  final bool enabled;

  /// A bool for switches, an int for numbers, a string otherwise.
  final Object value;
  final List<PanelOption> options;
  final int minimum;
  final int maximum;
  final String suffix;
  final String placeholder;

  /// For a folder setting: whether the plugin can list folders there to choose from (MediaFlo 1.17.5 and later).
  final bool browse;

  /// What the plugin last listed while someone browses, or null.
  final PluginListing? listing;

  factory PanelSetting.fromJson(Map<String, dynamic> j) {
    final type = switch (_str(j['type'])) {
      'switch' => SettingType.switchType,
      'choice' => SettingType.choice,
      'number' => SettingType.number,
      'folder' => SettingType.folder,
      _ => SettingType.text,
    };
    final raw = j['value'];
    return PanelSetting(
      key: _str(j['key']),
      type: type,
      label: _str(j['label']),
      note: _str(j['note']),
      enabled: j['enabled'] != false,
      value: switch (type) {
        SettingType.switchType => raw == true,
        SettingType.number => (_num(raw) ?? 0).toInt(),
        _ => _str(raw),
      },
      options: _list(j['options'], (o) => PanelOption(_str(o['value']), _str(o['label']))),
      minimum: (_num(j['minimum']) ?? 0).toInt(),
      maximum: (_num(j['maximum']) ?? 999999).toInt(),
      suffix: _str(j['suffix']),
      placeholder: _str(j['placeholder']),
      browse: _bool(j['browse']),
      listing: j['listing'] is Map ? PluginListing.fromJson(_map(j['listing'])) : null,
    );
  }
}

/// A plugin's listing of a folder only it can see, such as on its server, for a browsable folder setting.
class PluginListing {
  PluginListing({required this.path, required this.parent, required this.folders, required this.more, required this.loading, required this.problem});

  final String path;
  final String parent;
  final List<BrowseEntry> folders;
  final bool more;
  final bool loading;
  final String problem;

  factory PluginListing.fromJson(Map<String, dynamic> j) => PluginListing(
        path: _str(j['path']),
        parent: _str(j['parent']),
        folders: _list(j['folders'], (e) => BrowseEntry(name: _str(e['name']), path: _str(e['path']))),
        more: _bool(j['more']),
        loading: _bool(j['loading']),
        problem: _str(j['problem']),
      );
}

/// What a plugin action wants chosen first: nothing, files or a folder on the other computer.
enum PickKind { none, files, folder }

class PanelAction {
  PanelAction({
    required this.key,
    required this.label,
    required this.icon,
    required this.note,
    required this.enabled,
    required this.primary,
    required this.danger,
    required this.confirm,
    required this.pick,
    required this.extensions,
    required this.items,
  });

  final String key;
  final String label;
  final String icon;
  final String note;
  final bool enabled;
  final bool primary;
  final bool danger;
  final String confirm;
  final PickKind pick;
  final List<String> extensions;

  /// Whether the action works on the items chosen in the plugin's list.
  final bool items;

  factory PanelAction.fromJson(Map<String, dynamic> j) => PanelAction(
        key: _str(j['key']),
        label: _str(j['label']),
        icon: _str(j['icon']),
        note: _str(j['note']),
        enabled: j['enabled'] != false,
        primary: _bool(j['primary']),
        danger: _bool(j['danger']),
        confirm: _str(j['confirm']),
        pick: switch (_str(j['pick'])) {
          'files' => PickKind.files,
          'folder' => PickKind.folder,
          _ => PickKind.none,
        },
        extensions: [for (final e in (j['extensions'] is List ? j['extensions'] as List : const [])) _str(e)],
        items: _bool(j['items']),
      );

}

class BrowseEntry {
  BrowseEntry({required this.name, required this.path, this.size});
  final String name;
  final String path;
  final int? size;
}

class Listing {
  Listing({required this.path, required this.parent, required this.folders, required this.files, required this.more});

  final String path;
  final String parent;
  final List<BrowseEntry> folders;
  final List<BrowseEntry> files;
  final bool more;

  factory Listing.fromJson(Map<String, dynamic> j) => Listing(
        path: _str(j['path']),
        parent: _str(j['parent']),
        folders: _list(j['folders'], (e) => BrowseEntry(name: _str(e['name']), path: _str(e['path']))),
        files: _list(j['files'], (e) => BrowseEntry(name: _str(e['name']), path: _str(e['path']), size: _num(e['size'])?.toInt())),
        more: _bool(j['more']),
      );
}

/// What an action answered: whether it was done or started, and what to tell the user.
class ActionResult {
  ActionResult({required this.ok, required this.message, this.listing, this.data = const {}});
  final bool ok;
  final String message;
  final Listing? listing;

  /// The whole answer, for actions that send more than a message, such as file_details.
  final Map<String, dynamic> data;
}

/// One file before applying (file_details, MediaFlo 1.18.0 and later): what it is matched to, what applying will
/// change, its metadata, artwork and subtitles, and the results of searching again.
class FileDetails {
  FileDetails(this.j)
      : banner = _map(j['banner']),
        card = j['card'] is Map ? _map(j['card']) : null,
        artwork = _map(j['artwork']),
        search = _map(j['search']),
        artworkOptions = _map(j['artworkOptions']),
        frame = _map(j['frame']);

  final Map<String, dynamic> j;
  final Map<String, dynamic> banner;
  final Map<String, dynamic>? card;
  final Map<String, dynamic> artwork;
  final Map<String, dynamic> search;
  final Map<String, dynamic> artworkOptions;

  /// Grab frame there (MediaFlo 1.18.1 and later): whether it can, and whether it is taking one now.
  final Map<String, dynamic> frame;

  String get id => _str(j['id']);
  String get name => _str(j['name']);
  String get newName => _str(j['newName']);
  String get target => _str(j['target']);
  String get problem => _str(j['problem']);
  String get kind => _str(j['kind']);
  String get query => _str(j['query']);
  int get season => (_num(j['season']) ?? 0).toInt();
  int get episode => (_num(j['episode']) ?? 0).toInt();
  bool get sidecar => _str(j['sidecar']).isNotEmpty;
  String get status => _str(j['status']);
  String get level => _str(j['level']);
  bool get editable => j['editable'] != false;
  bool get matched => _bool(j['matched']);
  int get score => (_num(j['score']) ?? 0).round();
  String get source => _str(j['source']);
  String get link => _str(j['link']);
  String get episodeOrder => _str(j['episodeOrder']);

  /// The show's or movie's poster, as a public image address (MediaFlo 1.18.1 and later); "" when none is known yet.
  String get poster => _str(j['poster']);
  bool get canGrabFrame => _bool(frame['available']);

  /// What each card says while folded, as that computer words it (MediaFlo 1.18.3 and later); null before.
  String? summaryFor(String card) => j['summaries'] is Map ? _str((j['summaries'] as Map)[card]) : null;
  bool get grabbingFrame => _bool(frame['running']);
  String get summary => _str(j['summary']);
  List<Map<String, dynamic>> get steps => _list(j['steps'], (e) => e);
  List<Map<String, dynamic>> get fields => _list(j['fields'], (e) => e);
  List<Map<String, dynamic>> get subtitles => _list(j['subtitles'], (e) => e);

  /// The Artwork tab's Save switches for media server artwork, such as show and season posters (MediaFlo 1.18.2 and
  /// later): [{"key", "name", "on", "servers", "purpose", "where"}]. They are that computer's settings, for every file.
  List<Map<String, dynamic>> get serverArt => _list(j['serverArt'], (e) => e);
  List<Map<String, dynamic>> get results => _list(search['results'], (e) => e);
  List<Map<String, dynamic>> get artworkChoices => _list(artworkOptions['options'], (e) => e);
  bool get searching => _bool(search['running']);
  bool get loadingArtwork => _bool(artworkOptions['running']);

  /// Whether something is still being looked up there, so the page asks again soon.
  bool get busy => searching || loadingArtwork || grabbingFrame || (matched && poster.isEmpty && _bool(j['posterLoading']));
}

String str(Object? v) => _str(v);
bool flag(Object? v) => _bool(v);
int whole(Object? v) => (_num(v) ?? 0).round();
