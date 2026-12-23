import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../l10n/app_localizations.dart';
import '../player/youtube_url.dart';

typedef YouTubeEntry = ({String videoId, String title});

Future<YouTubeEntry?> showYouTubeLinkDialog(
  BuildContext context, {
  String? sharedVideoId,
}) => showDialog<YouTubeEntry>(
  context: context,
  builder: (_) => _YouTubeLinkDialog(sharedVideoId: sharedVideoId),
);

class _YouTubeLinkDialog extends StatefulWidget {
  const _YouTubeLinkDialog({this.sharedVideoId});

  final String? sharedVideoId;

  @override
  State<_YouTubeLinkDialog> createState() => _YouTubeLinkDialogState();
}

class _YouTubeLinkDialogState extends State<_YouTubeLinkDialog> {
  late final _link = TextEditingController(
    text: switch (widget.sharedVideoId) {
      final id? => 'https://youtu.be/$id',
      null => '',
    },
  );
  final _title = TextEditingController();
  bool _linkInvalid = false;

  @override
  void dispose() {
    _link.dispose();
    _title.dispose();
    super.dispose();
  }

  void _submit(String defaultTitle) {
    final videoId = parseYouTubeVideoId(_link.text);
    if (videoId == null) {
      setState(() => _linkInvalid = true);
      return;
    }
    final title = _title.text.trim();
    closePopup(context, (
      videoId: videoId,
      title: title.isEmpty ? defaultTitle : title,
    ));
  }

  void _clearLinkError() {
    if (_linkInvalid) setState(() => _linkInvalid = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final defaultTitle = l10n.libraryYouTubeDefaultTitle(DateTime.now());
    final linkPrefilled = widget.sharedVideoId != null;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.libraryAddYouTube),
      content: TypedInputGuard(
        controllers: [_link, _title],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _link,
              autofocus: !linkPrefilled,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              onChanged: (_) => _clearLinkError(),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: l10n.libraryLinkLabel,
                errorText: _linkInvalid ? l10n.libraryLinkInvalid : null,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              autofocus: linkPrefilled,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(defaultTitle),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: l10n.libraryTitleOptionalLabel,
                hintText: defaultTitle,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => closePopup(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => _submit(defaultTitle),
          child: Text(l10n.libraryAddConfirm),
        ),
      ],
    );
  }
}
