import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';

class LibrarySearchField extends StatelessWidget {
  const LibrarySearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onChanged;
  final VoidCallback onClose;

  void _clear() {
    controller.clear();
    focusNode.requestFocus();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = BarColors.of(context);
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: side,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: ListenableBuilder(
        listenable: Listenable.merge([controller, focusNode]),
        builder: (context, _) {
          final isActive = focusNode.hasFocus || controller.text.isNotEmpty;
          return TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onChanged: (_) => onChanged(),
            onTapOutside: (_) => focusNode.unfocus(),
            decoration: InputDecoration(
              hintText: l10n.librarySearch,
              filled: true,
              fillColor: colors.tile,
              border: border(BorderSide.none),
              enabledBorder: border(
                isActive ? BorderSide(color: colors.accent) : BorderSide.none,
              ),
              focusedBorder: border(BorderSide(color: colors.accent, width: 2)),
              prefixIcon: isActive
                  ? IconButton(
                      tooltip: l10n.librarySearchBack,
                      onPressed: onClose,
                      icon: const Icon(Icons.arrow_back),
                    )
                  : const Icon(Icons.search),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.librarySearchClear,
                      onPressed: _clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class FolderHeader extends StatelessWidget {
  const FolderHeader({
    super.key,
    required this.name,
    required this.parentName,
    required this.onBack,
    required this.onNewFolder,
    this.menu,
  });

  final String name;
  final String? parentName;
  final VoidCallback? onBack;
  final VoidCallback? onNewFolder;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(
                tooltip: l10n.libraryFolderBack,
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
              )
            else
              const SizedBox(width: 12),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (parentName case final parentName?)
                    Text(
                      parentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: colors.mutedText),
                    ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onNewFolder != null)
              IconButton(
                tooltip: l10n.libraryNewFolder,
                onPressed: onNewFolder,
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
            ?menu,
          ],
        ),
      ),
    );
  }
}

class LibrarySection extends StatelessWidget {
  const LibrarySection({super.key, required this.label, this.onSelect});

  final String label;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: BarColors.of(context).mutedText),
            ),
          ),
          if (onSelect != null)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(96, 48),
                maximumSize: Size.fromWidth(
                  MediaQuery.sizeOf(context).width * 0.6,
                ),
                textStyle: Theme.of(context).textTheme.titleMedium,
              ),
              onPressed: onSelect,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(AppLocalizations.of(context).librarySelect),
              ),
            ),
        ],
      ),
    ),
  );
}
