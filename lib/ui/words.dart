/// What the app says, taken word for word from the desktop's Remote MediaFlo window (`words` in
/// mediaflo/remote_view.py) so both read the same. Phone-only text is at the end.
class Words {
  static const title = 'MediaFlo Remote';
  static const addTitle = 'Add a computer';
  static const editTitle = 'Change this computer';
  static const addHint =
      'On the other computer, turn on Settings → Remote access and copy its pairing code. Both computers need Tailscale running.';
  static const add = 'Add computer';
  static const edit = 'Edit…';
  static const delete = 'Remove…';
  static const refresh = 'Refresh';
  static const computerMenu = 'This computer';
  static const refreshTip = 'Ask it again what it is doing now.';
  static const testConnection = 'Test connection';
  static const sinceLastLook = 'Since you last looked';
  static const pinComputer = 'Pin to the top';
  static const colorsEverywhere = 'Use its colors everywhere';
  static String colorsFrom(String name) => 'Using $name\'s colors for every computer. Choose it again in its gear menu to follow each computer.';
  static const unpinComputer = 'Unpin';
  static String pluginBusy(String name) => '$name is busy';
  static const pluginBusyDetail = 'Some of its actions wait until it is done. Its progress is above.';
  static const searchFiles = 'Search the file queue';
  static const filterAll = 'All';
  static const filterReview = 'Needs a look';
  static const filterMatched = 'Matched';
  static const filterUnmatched = 'Not matched';
  static const showMore = 'Show more';
  static const noMatchingFiles = 'No files match';
  static String showing(int shown, int matching) => 'Showing $shown of $matching';
  static const connectionLocal = 'Local network';
  static const connectionTailscale = 'Tailscale';
  static const connectingPill = 'Connecting';
  static const connectionStale = 'Not answering';
  static const neverSeen = 'Not seen yet';

  /// How long ago, in a few words: just now, 40 s ago, 5 min ago, 3 h ago, or 2 d ago.
  static String ago(DateTime when, [DateTime? now]) {
    final gone = (now ?? DateTime.now()).difference(when);
    if (gone.inSeconds < 10) return 'just now';
    if (gone.inSeconds < 60) return '${gone.inSeconds} s ago';
    if (gone.inMinutes < 60) return '${gone.inMinutes} min ago';
    if (gone.inHours < 24) return '${gone.inHours} h ago';
    return '${gone.inDays} d ago';
  }

  static String lastSeen(DateTime when) => 'Last seen ${ago(when)}';
  static const connecting = 'Connecting…';
  static const notConnected = 'Not connected';
  static const tryAgain = 'Try again';
  static const name = 'Name';
  static const namePlaceholder = 'Living room PC';
  static const address = 'Tailscale name or address';
  static const addressPlaceholder = 'windows-vm or 100.101.102.103';
  static const port = 'Port';
  static const code = 'Pairing code';
  static const codePlaceholder = 'From Settings → Remote access on that computer';
  static const save = 'Save and connect';
  static const cancel = 'Cancel';
  static const automation = 'Automation';
  static const files = 'File queue';
  static const plugins = 'Plugins';
  static const run = 'Run now';
  static const retry = 'Look again';
  static const clear = 'Clear';
  static const tryNow = 'Try now';
  static const runTip = 'Look through the watched folders there now and apply what can be applied on its own.';
  static const retryTip = 'Look now, trying the files earlier looks set aside as if they were new.';
  static const clearTip = 'Remove the finished looks from the list there. Files and Undo are not changed.';
  static const tryNowTip = 'Skip the waiting period for this file once. Only if it has finished copying or downloading.';
  static const noLooksTitle = 'No looks yet';
  static const noLooks = 'Each look that finds new files is listed here.';
  static const noFilesTitle = 'The file queue there is empty';
  static const noFiles = 'Files added to MediaFlo on that computer are listed here, to match and apply from this one.';
  static const noPanelsTitle = 'No plugins to control';
  static const noPanels =
      'No plugins are on there, or controlling them from other computers is turned off in its Settings → Remote access.';
  static const selectAll = 'Select all';
  static const match = 'Match';
  static const apply = 'Apply';
  static const remove = 'Remove from list';
  static const removeShort = 'Remove';
  static const matchTip = 'Match the selected files there with the top result, as Match all does.';
  static const applyTip =
      'Apply the selected files there. Files that would replace one already at the destination are left to do there.';
  static const removeTip = 'Take the selected files out of the list there. The files on disk are not changed.';
  static const pause = 'Pause';
  static const resume = 'Resume';
  static const stop = 'Stop';
  static const score = 'Score';
  static const startPlugin = 'Start it there';
  static const startPluginTip = 'Open the plugin on that computer, out of sight, so it can be used from here.';
  static const notOpen = 'Not running there';
  static const noRemote = 'Cannot be controlled from here';
  static const noRemoteDetails = 'This version of the plugin does not offer remote control. Update it on that computer.';
  static const pluginSettings = 'Settings';
  static const pluginFiles = 'Queue';
  static const noPluginFiles = 'Nothing is queued.';
  static const noPluginFilesHint = 'Add files with the buttons above, or on that computer.';
  static const moreActions = 'More';
  static const moreActionsTip = 'More of what this plugin can do there';
  static const pickFiles = 'Choose files there';
  static const pickFolder = 'Choose a folder there';
  static const up = 'Up';
  static const useFolder = 'Use this folder';
  static const useChosen = 'Use chosen';
  static const emptyFolder = 'Nothing to choose here';
  static const moreFiles = 'Only the first 2000 are listed.';
  static const loading = 'Loading…';
  static const browse = 'Browse…';
  static const places = 'Places';

  // One file before applying (MediaFlo 1.18.0 and later).
  static const fileTitle = 'File';
  static const batchRename = 'Batch rename…';
  static const renameShort = 'Rename…';
  static const batchRenameTip = 'Rename the selected files there from one pattern with a counter';
  static const renameTitle = 'Rename selected files';
  static const renameSummary = 'Files are numbered in the order shown. Leave out the extension; each file keeps its own. Tags are not changed.';
  static const pattern = 'Pattern';
  static const insertCounter = 'Insert counter';
  static const insertOriginal = 'Insert original name';
  static const start = 'Start';
  static const digits = 'Digits';
  static const step = 'Step';
  static const shareNumbers = "Give a title's subtitles in each language, and its thumbnail, one number";
  static const sortFiles = 'Sort files';
  static const moveUp = 'Move up';
  static const moveDown = 'Move down';
  static const renameFiles = 'Rename files';
  static const matchMenu = 'Match';
  static const reviewMatches = 'Review matches…';
  static const reviewMatchesTip = 'Search the selected files there, and choose the match for each before using them';
  static const matchTop = 'Match top results';
  static const matchTopTip = 'Match the selected files there with the top result, as Match all does';
  static const reviewTitle = 'Review matches';
  static const reviewHint = 'Choose the match for each file. Nothing is written until you apply.';
  static const skip = 'Leave as it is';
  static const useThese = 'Use these';
  static const searching = 'Searching…';
  static const matchSection = 'Match';
  static const searchAgain = 'Search again';
  static const searchTip = 'Search the sources again, with this search';
  static const search = 'Search';
  static const searchFor = 'Search for';
  static const movie = 'Movie';
  static const tv = 'TV episode';
  static const season = 'Season';
  static const episode = 'Episode';
  static const results = 'Results';
  static const useResult = 'Use';
  static const changesSection = 'What applying changes';
  static const nameSection = 'New name';
  static const saveName = 'Save name';
  static const metadataSection = 'Metadata';
  static const artworkSection = 'Artwork';
  static const otherArtwork = 'Other artwork…';
  static const artworkMatch = "The match's";
  static const artworkOwn = "The file's own";
  static const artworkNone = 'None';
  static const artworkChosen = 'The one you chose';
  static const subtitlesSection = 'Subtitles';
  static const noSubtitles = 'No subtitles are linked to this file.';
  static const language = 'Language';
  static const captions = 'CC/SDH';
  static const forced = 'Forced';
  static const applyThis = 'Apply this file';
  static const openSource = 'Open on';
  static const needsNewer = 'File details need MediaFlo 1.18.0 or later on that computer.';
  static const unchanged = 'Already in the file';
  static const willWrite = 'Will be written';
  static const locked = 'Kept as it is';
  static const showAllFields = 'Show every field';
  static const showChanges = 'Show only what changes';
  static const was = 'Replaces';
  static const keptShort = 'Kept';
  static const noFieldChanges = 'No field changes';
  static String fieldChanges(int changed, int total) => changed == 0 ? noFieldChanges : '$changed of $total fields change';
  static String subtitleCount(int n) => n == 0 ? 'None' : n == 1 ? '1 subtitle' : '$n subtitles';
  static const grabFrame = 'Grab frame…';
  static const grabFrameTip = 'Take a frame from the video there as the artwork';
  static const frameTitle = 'Grab a frame';
  static const frameSummary = 'Choose a moment in the video. The frame is taken there at full resolution.';
  static const frameLoading = 'Loading preview…';
  static const frameBack = '−5 s';
  static const frameForward = '+5 s';
  static const useFrame = 'Use this frame';
  static const takingFrame = 'Taking the full-quality frame…';
  static const noPoster = 'No poster';
  static const viaLocal = 'local network';
  static const flowTitle = 'AutomationFlo';
  static const flowTip = 'See how files move into, through, and out of MediaFlo there, with its plugins';
  static const flowHint = 'Tap a tile to see what it does, its folders, and where it is set up.';
  static const flowNeedsNewer = 'AutomationFlo needs MediaFlo 1.18.4 or later on that computer.';
  static const flowMissing = 'This folder is not there';
  static const flowSimplify = 'Simplify';
  static const flowSimplifyTip = 'Leave out what is turned off, so only what happens now shows';
  static const flowShowAll = 'Show everything';
  static const flowHelpTitle = 'How to read AutomationFlo';
  static const flowHelpText = 'Files move down the page: where they come from, the plugins that prepare them, MediaFlo, '
      'what sends them on, and where they end up. Each tile lists where it sends files: what happens by hand says so, '
      'orange needs a look, and a dot means it is working (blue), turned off (gray), or needs a look (orange).';
  static const flowGotIt = 'Got it';
  static const flowEmptyTitle = 'Not much to show yet';
  static const flowEmptyText = 'Files added by hand go through MediaFlo to its folders. On that computer, choose watch '
      'folders in Settings, Automation, or add plugins, and AutomationFlo shows where else files come from and go.';
  static String flowHidden(int count) => count == 1 ? '1 tile turned off, not shown' : '$count tiles turned off, not shown';
  static const flowByHand = 'by hand';
  static const flowOff = 'off';
  static const flowWorking = 'working';
  static const flowSendsTo = 'Sends to';
  static String flowSetUpIn(String page) => 'Set up there in Settings, ${settingsPages[page] ?? page}';
  static String flowSetUpInPlugin(String label) => 'Set up there: $label';
  static const settingsPages = {
    'general': 'General', 'file_list': 'File list', 'metadata': 'Matching & metadata', 'filenames': 'Filenames',
    'output': 'Saving files', 'subtitles': 'Subtitles', 'artwork': 'Artwork', 'automation': 'Automation',
    'flow': 'AutomationFlo', 'remote': 'Remote access', 'undo': 'Undo history', 'plugins': 'Plugins',
  };
  static const serverArtSection = 'Media server artwork';
  static const serverArtHint =
      'Saved beside the files when they are applied, for media servers such as Plex. These are the choices in Settings → Artwork there, for every file.';
  static String serverArtSaved(int on, int total) => '$on of $total saved';
  static const replaceTitle = 'Replace files?';
  static const replace = 'Replace';
  static const nothingApplied = 'Nothing was applied.';
  static String andMore(int n) => 'and $n more';
  static const viaTailscale = 'Tailscale';
  static const position = 'Moment in the video';
  static const placesTip = 'Go to the home folder, a watched folder, or a drive there';
  static const browseTip = 'Choose the folder from the ones the plugin can see there';
  static const pauseAutomation = 'Pause automation';
  static const resumeAutomation = 'Resume automation';
  static const pauseShort = 'Pause';
  static const resumeShort = 'Resume';

  // Confirmations, as the desktop asks them.
  static const removeComputerTitle = 'Remove computer';
  static String removeComputer(String name) => 'Stop connecting to $name? Its MediaFlo is not changed.';
  static const tryNowTitle = 'Skip the waiting period?';
  static String tryNowAsk(String path) => 'Only continue if this file is finished copying or downloading:\n\n$path\n\n'
      'Automation will run a normal look, but skip the waiting period for this file once. It may rename, move, or edit the file.';
  static String applyTitle(String name) => 'Apply on $name?';
  static String applyAsk(int n, String name) => n == 1
      ? 'Apply 1 file on $name? It is renamed, tagged, and moved as set up there. Undo is there too.'
      : 'Apply $n files on $name? They are renamed, tagged, and moved as set up there. Undo is there too.';
  static const removeFilesTitle = 'Remove files';
  static String removeAsk(int n, String name) => n == 1
      ? 'Remove 1 file from the list on $name and discard its unapplied changes? The file on disk is not changed.'
      : 'Remove $n files from the list on $name and discard their unapplied changes? The files on disk are not changed.';
  static const stopTitle = 'Stop?';
  static const stopAsk = 'Stop what this plugin is doing there? Finished files are kept.';

  static String fileCount(int n) => n == 1 ? '1 file' : '$n files';
  static String chooseFiles(int n) => '${fileCount(n)} · tick files to match, rename, remove, or apply them';
  static String selected(int n) => '$n selected';
  static String firstFiles(int shown, int total) => 'The first $shown of $total files · tick files to match, rename, remove, or apply them';
  static String titleFor(String name, String version) => '$name · MediaFlo $version';

  // Form problems.
  static const needAddress = "Enter the other computer's Tailscale name or address.";
  static const badPort = 'The port is a number from 1 to 65535.';
  static const needCode = 'Enter the pairing code from Settings → Remote access on that computer.';

  // Phone only.
  static const scanQr = 'Scan QR code';
  static const pasteLink = 'Paste link';
  static const pairTitle = 'Pair with a code';
  static const pairHint = 'In MediaFlo on the other computer, open Settings → Remote access and show its QR code.';
  static const linkPlaceholder = 'Or paste a mediaflo://pair link here';
  static const noLinkOnClipboard = 'The clipboard does not hold a MediaFlo pairing link.';
  static const codeKeptSafe = "The pairing code gives full control of that MediaFlo. It is kept in this device's secure storage.";
  static const noComputerTitle = 'No computer yet';
  static const noComputerHint =
      "Add the computer running MediaFlo. Both devices need Tailscale, and Remote access turned on in MediaFlo's Settings.";
  static const appSettings = 'App settings';
  static const loadingDetails = 'Loading details…';
  static const noDetails = 'No details to show';
  static const noDetailsHint = 'The plugin did not send a page for this item.';
  static String openDetails(String title) => 'Open details of $title';
  static String tileSelected(String title, bool chosen) => chosen ? '$title, selected' : title;
  static String percentLabel(int percent) => '$percent percent';
}
