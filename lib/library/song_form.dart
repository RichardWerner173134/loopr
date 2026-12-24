import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../player/youtube_url.dart';
import '../practice/bar_colors.dart';
import 'folder_picker.dart';
import 'library_tree.dart';
import 'youtube_info.dart';

typedef SongDetails = ({String title, String? artist, String? note});
typedef YouTubeEntry = ({String videoId, SongDetails details, int? folderId});

Future<SongDetails?> showEditSongForm(BuildContext context, Song song) =>
    _showFullScreen(context, _EditSongForm(song: song));

Future<YouTubeEntry?> showYouTubeForm(
  BuildContext context, {
  required LibraryTree tree,
  int? folderId,
  String? sharedVideoId,
}) => _showFullScreen(
  context,
  _YouTubeForm(tree: tree, folderId: folderId, sharedVideoId: sharedVideoId),
);

Future<T?> _showFullScreen<T>(BuildContext context, Widget form) =>
    showDialog<T>(
      context: context,
      useSafeArea: false,
      builder: (_) => Dialog.fullscreen(child: form),
    );

String? _textOrNull(TextEditingController controller) =>
    switch (controller.text.trim()) {
      '' => null,
      final text => text,
    };

class _EditSongForm extends StatefulWidget {
  const _EditSongForm({required this.song});

  final Song song;

  @override
  State<_EditSongForm> createState() => _EditSongFormState();
}

class _EditSongFormState extends State<_EditSongForm> {
  late final _title = TextEditingController(text: widget.song.title);
  late final _artist = TextEditingController(text: widget.song.artist);
  late final _note = TextEditingController(text: widget.song.note);

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _textOrNull(_title);
    if (title == null) return;
    closePopup<SongDetails>(context, (
      title: title,
      artist: _textOrNull(_artist),
      note: _textOrNull(_note),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _title,
      builder: (context, _) => _FormPage(
        heading: l10n.libraryEditTitle,
        confirmLabel: l10n.commonSave,
        onConfirm: _textOrNull(_title) == null ? null : _submit,
        child: TypedInputGuard(
          controllers: [_title, _artist, _note],
          child: Column(
            children: [
              _FormField(controller: _title, label: l10n.libraryTitleLabel),
              _FormField(controller: _artist, label: l10n.libraryArtistLabel),
              _NoteField(controller: _note, onDone: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _YouTubeForm extends ConsumerStatefulWidget {
  const _YouTubeForm({required this.tree, this.folderId, this.sharedVideoId});

  final LibraryTree tree;
  final int? folderId;
  final String? sharedVideoId;

  @override
  ConsumerState<_YouTubeForm> createState() => _YouTubeFormState();
}

class _YouTubeFormState extends ConsumerState<_YouTubeForm> {
  late final _link = TextEditingController(
    text: switch (widget.sharedVideoId) {
      final id? => 'https://youtu.be/$id',
      null => '',
    },
  );
  final _title = TextEditingController();
  final _artist = TextEditingController();
  final _note = TextEditingController();
  late int? _folderId = widget.folderId;
  bool _isPickingFolder = false;
  bool _linkInvalid = false;
  bool _isLookingUp = false;
  String? _videoId;
  String _suggestedTitle = '';
  String? _suggestedArtist;

  Song? get _existing => switch (_videoId) {
    final id? => widget.tree.withSource(YouTubeSource(id)),
    null => null,
  };

  bool get _hasTypedInput =>
      _title.text != _suggestedTitle ||
      _artist.text.isNotEmpty ||
      _note.text.isNotEmpty ||
      (widget.sharedVideoId == null && _link.text.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _followLink();
  }

  @override
  void dispose() {
    _link.dispose();
    _title.dispose();
    _artist.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onLinkChanged() => setState(() {
    _linkInvalid = false;
    _followLink();
  });

  void _followLink() {
    final videoId = parseYouTubeVideoId(_link.text);
    if (videoId == _videoId) return;
    _videoId = videoId;
    _suggest(null);
    _isLookingUp = videoId != null && _existing == null;
    if (_isLookingUp) _lookUp(videoId!);
  }

  Future<void> _lookUp(String videoId) async {
    final info = await ref.read(youTubeLookupProvider)(videoId);
    if (!mounted || videoId != _videoId) return;
    setState(() {
      _isLookingUp = false;
      _suggest(info);
    });
  }

  void _suggest(YouTubeInfo? info) {
    final title = info?.title ?? '';
    if (_title.text == _suggestedTitle || _title.text.isEmpty) {
      _title.text = title;
    }
    _suggestedTitle = title;
    _suggestedArtist = info == null ? null : suggestArtist(info);
  }

  void _submit() {
    final videoId = _videoId;
    if (videoId == null) {
      setState(() => _linkInvalid = true);
      return;
    }
    if (_isLookingUp && _textOrNull(_title) == null) return;
    closePopup<YouTubeEntry>(context, (
      videoId: videoId,
      details: (
        title:
            _textOrNull(_title) ??
            AppLocalizations.of(context)
                .libraryYouTubeDefaultTitle(DateTime.now()),
        artist: _textOrNull(_artist),
        note: _textOrNull(_note),
      ),
      folderId: _folderId,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final existing = _existing;
    return ListenableBuilder(
      listenable: Listenable.merge([_title, _artist]),
      builder: (context, _) => _FormPage(
        heading: l10n.libraryAddYouTube,
        confirmLabel: existing == null
            ? l10n.libraryAddConfirm
            : l10n.libraryOpenExisting,
        onConfirm: _isLookingUp && _textOrNull(_title) == null ? null : _submit,
        child: TypedInputGuard(
          controllers: [_link, _title, _artist, _note],
          isEdited: () => _hasTypedInput,
          child: Column(
            children: [
              _FormField(
                controller: _link,
                label: l10n.libraryLinkLabel,
                autofocus: widget.sharedVideoId == null,
                keyboardType: TextInputType.url,
                onChanged: (_) => _onLinkChanged(),
                errorText: _linkInvalid ? l10n.libraryLinkInvalid : null,
                helperText: existing == null
                    ? null
                    : l10n.libraryAlreadyThere(existing.title),
              ),
              if (existing == null) ..._detailFields(l10n),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _detailFields(AppLocalizations l10n) => [
    _FormField(
      controller: _title,
      label: l10n.libraryTitleLabel,
      maxLines: 3,
      helperText: _isLookingUp
          ? l10n.libraryTitleLoading
          : _suggestedTitle.isEmpty
          ? null
          : l10n.libraryTitleSuggested,
    ),
    _FormField(
      controller: _artist,
      label: l10n.libraryArtistLabel,
      suffix: switch (_suggestedArtist) {
        final artist? when _artist.text.isEmpty => _ArtistSuggestion(
          artist: artist,
          onAccept: () => _artist.text = artist,
        ),
        _ => null,
      },
    ),
    if (widget.tree.hasFolders)
      _FolderField(
        tree: widget.tree,
        folderId: _folderId,
        isOpen: _isPickingFolder,
        onToggle: () => setState(() => _isPickingFolder = !_isPickingFolder),
        onPick: (folderId) => setState(() {
          _folderId = folderId;
          _isPickingFolder = false;
        }),
      ),
    _NoteField(controller: _note, onDone: _submit),
  ];
}

class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.heading,
    required this.confirmLabel,
    required this.onConfirm,
    required this.child,
  });

  final String heading;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: AppLocalizations.of(context).commonCancel,
        onPressed: () => closePopup(context),
        icon: const Icon(Icons.close),
      ),
      title: Text(heading),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: child,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                textStyle: Theme.of(context).textTheme.titleMedium,
              ),
              onPressed: onConfirm,
              child: Text(confirmLabel),
            ),
          ),
        ],
      ),
    ),
  );
}

InputDecoration _decoration(BuildContext context, String label) {
  final colors = BarColors.of(context);
  OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: side,
  );
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: colors.tile,
    border: border(BorderSide(color: colors.line)),
    enabledBorder: border(BorderSide(color: colors.line)),
    focusedBorder: border(BorderSide(color: colors.accent, width: 2)),
    helperMaxLines: 3,
    errorMaxLines: 2,
  );
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.suffix,
    this.autofocus = false,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.onDone,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final Widget? suffix;
  final bool autofocus;
  final int maxLines;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onDone;

  bool get _isLink => keyboardType == TextInputType.url;

  void _clear() {
    controller.clear();
    onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        autofocus: autofocus,
        minLines: 1,
        maxLines: maxLines,
        keyboardType: keyboardType,
        autocorrect: !_isLink,
        textCapitalization: _isLink
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        textInputAction: onDone == null
            ? TextInputAction.next
            : TextInputAction.done,
        onSubmitted: (_) => onDone?.call(),
        onChanged: onChanged,
        decoration: _decoration(context, label).copyWith(
          hintText: hintText,
          helperText: helperText,
          errorText: errorText,
          suffixIcon:
              suffix ??
              (value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: AppLocalizations.of(context).libraryClearField,
                      onPressed: _clear,
                      icon: const Icon(Icons.close),
                    )),
        ),
      ),
    ),
  );
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller, required this.onDone});

  final TextEditingController controller;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _FormField(
      controller: controller,
      label: l10n.libraryNoteLabel,
      hintText: l10n.libraryNoteHint,
      onDone: onDone,
    );
  }
}

class _ArtistSuggestion extends StatelessWidget {
  const _ArtistSuggestion({required this.artist, required this.onAccept});

  final String artist;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.5,
      ),
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onAccept,
        icon: const Icon(Icons.add),
        label: Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}

class _FolderField extends StatelessWidget {
  const _FolderField({
    required this.tree,
    required this.folderId,
    required this.isOpen,
    required this.onToggle,
    required this.onPick,
  });

  final LibraryTree tree;
  final int? folderId;
  final bool isOpen;
  final VoidCallback onToggle;
  final ValueChanged<int?> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final path = [for (final folder in tree.pathTo(folderId)) folder.name];
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              FocusScope.of(context).unfocus();
              onToggle();
            },
            child: InputDecorator(
              decoration: _decoration(context, l10n.libraryFolderLabel)
                  .copyWith(
                    prefixIcon: Icon(
                      path.isEmpty ? Icons.home : Icons.folder,
                      color: BarColors.of(context).accent,
                    ),
                    suffixIcon: Icon(
                      isOpen ? Icons.expand_less : Icons.expand_more,
                    ),
                  ),
              child: Text(
                path.isEmpty ? l10n.libraryTitle : path.join(' › '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (isOpen) FolderPicker(tree: tree, onPick: onPick),
        ],
      ),
    );
  }
}
