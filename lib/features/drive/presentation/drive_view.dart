import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mime/mime.dart';
import 'package:open_file/open_file.dart' as open_file;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tmail_ui_user/features/drive/data/drive_api.dart';
import 'package:tmail_ui_user/features/drive/presentation/drive_format.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Fannana: the artist's Mailflare Drive (files, folders, sharing, trash).
///
/// Opened from the mailbox menu when the server lists Drive in the JMAP
/// session (`DriveCapability`). Self-contained: its state is the folder
/// stack and the current listing, fetched again after every change.
class DriveView extends StatefulWidget {
  const DriveView({super.key, required this.api});

  final DriveApi api;

  static Future<void> open(BuildContext context, DriveApi api) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DriveView(api: api)));

  @override
  State<DriveView> createState() => _DriveViewState();
}

class _DriveViewState extends State<DriveView> {
  DriveApi get _api => widget.api;

  var _section = DriveSection.my;
  final List<DriveCrumb> _folders = [];
  DriveListing? _listing;
  bool _loading = true;
  bool _failed = false;
  String? _uploadName;
  double? _uploadProgress;
  String? _busyMessage;

  bool get _inFolder => _folders.isNotEmpty;
  bool get _canAdd => _section != DriveSection.trash && (_inFolder ? (_listing?.canEdit ?? false) : _section == DriveSection.my);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final listing = await _api.list(view: _section, parentId: _inFolder ? _folders.last.id : null);
      if (!mounted) return;
      setState(() {
        _listing = listing;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _openSection(DriveSection section) {
    if (section == _section && !_inFolder) return;
    setState(() {
      _section = section;
      _folders.clear();
      _listing = null;
    });
    _load();
  }

  void _openFolder(DriveItem folder) {
    setState(() {
      _folders.add(DriveCrumb(folder.id, folder.name));
      _listing = null;
    });
    _load();
  }

  bool _goUp() {
    if (!_inFolder) return false;
    setState(() {
      _folders.removeLast();
      _listing = null;
    });
    _load();
    return true;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorText(Object error) {
    final l10n = AppLocalizations.of(context);
    if (error is DriveException) {
      if (error.isTooLarge) return l10n.driveTooLarge;
      if (error.message != null && error.message!.isNotEmpty) return error.message!;
    }
    return l10n.driveActionFailed;
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    try {
      await action();
      if (done != null) _toast(done);
    } catch (error) {
      _toast(_errorText(error));
    }
    await _load();
  }

  Future<String?> _askName({required String title, required String action, String initial = ''}) {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.driveFolderName),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(action)),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _newFolder() async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(title: l10n.driveNewFolder, action: l10n.driveCreate);
    if (name == null || name.isEmpty) return;
    await _run(() => _api.createFolder(name, parentId: _inFolder ? _folders.last.id : null));
  }

  Future<void> _upload() async {
    final l10n = AppLocalizations.of(context);
    final picked = await FilePicker.pickFiles();
    final file = picked.firstOrNull;
    if (file == null || file.path == null) return;
    final name = file.name;
    setState(() {
      _uploadName = name;
      _uploadProgress = 0;
    });
    try {
      await _api.upload(
        File(file.path!),
        name: name,
        contentType: lookupMimeType(file.path!) ?? 'application/octet-stream',
        parentId: _inFolder ? _folders.last.id : null,
        onProgress: (sent, total) {
          if (!mounted) return;
          setState(() => _uploadProgress = total == 0 ? 1 : sent / total);
        },
      );
      _toast(l10n.driveUploaded(name));
    } catch (error) {
      _toast(error is DriveException && error.isTooLarge ? l10n.driveTooLarge : l10n.driveUploadFailed(name));
    } finally {
      if (mounted) {
        setState(() {
          _uploadName = null;
          _uploadProgress = null;
        });
      }
    }
    await _load();
  }

  void _showAddSheet() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: Text(l10n.driveUploadFile),
            onTap: () {
              Navigator.of(context).pop();
              _upload();
            },
          ),
          ListTile(
            leading: const Icon(Icons.create_new_folder_outlined),
            title: Text(l10n.driveNewFolder),
            onTap: () {
              Navigator.of(context).pop();
              _newFolder();
            },
          ),
        ]),
      ),
    );
  }

  /// Downloads the file to a temporary folder; the copy goes when the system clears it.
  Future<String?> _fetch(DriveItem item) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busyMessage = l10n.driveOpening(item.name));
    try {
      final directory = await getTemporaryDirectory();
      final folder = Directory('${directory.path}/drive/${item.id}');
      await folder.create(recursive: true);
      final path = '${folder.path}/${DriveFormat.safeFileName(item.name)}';
      await _api.download(item, path);
      return path;
    } catch (error) {
      _toast(_errorText(error));
      return null;
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  Future<void> _openFile(DriveItem item) async {
    final path = await _fetch(item);
    if (path == null) return;
    final result = await open_file.OpenFile.open(path, type: Platform.isAndroid ? item.contentType : null);
    if (result.type != open_file.ResultType.done) await _shareFile(item, path: path);
  }

  Future<void> _shareFile(DriveItem item, {String? path}) async {
    final local = path ?? await _fetch(item);
    if (local == null) return;
    await SharePlus.instance.share(ShareParams(files: [XFile(local, mimeType: item.contentType, name: item.name)]));
  }

  Future<void> _copyLink(DriveItem item) async {
    final l10n = AppLocalizations.of(context);
    try {
      final token = item.linkToken ?? await _api.setLink(item.id, true);
      if (token == null) throw const DriveException(null, null);
      await Clipboard.setData(ClipboardData(text: _api.publicLink(token).toString()));
      _toast(l10n.driveLinkCopied);
    } catch (error) {
      _toast(_errorText(error));
    }
    await _load();
  }

  Future<void> _rename(DriveItem item) async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(title: l10n.driveRename, action: l10n.driveRename, initial: item.name);
    if (name == null || name.isEmpty || name == item.name) return;
    await _run(() => _api.rename(item.id, name));
  }

  Future<void> _deleteForever(DriveItem item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.driveConfirmDeleteForever(item.name)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.driveDeleteForever)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => _api.deleteForever(item.id), done: l10n.driveDeleted);
  }

  void _showActions(DriveItem item) {
    final l10n = AppLocalizations.of(context);
    final inTrash = _section == DriveSection.trash && !_inFolder;
    final actions = <(IconData, String, VoidCallback)>[
      if (!inTrash && !item.isFolder) (Icons.ios_share, l10n.driveShare, () => _shareFile(item)),
      if (!inTrash && item.isOwner && !item.isAttachment) (Icons.link, l10n.driveCopyLink, () => _copyLink(item)),
      if (!inTrash && item.isOwner && item.linkToken != null)
        (Icons.link_off, l10n.driveTurnOffLink, () => _run(() => _api.setLink(item.id, false), done: l10n.driveLinkTurnedOff)),
      if (!inTrash && item.canEdit && !item.isAttachment) (Icons.drive_file_rename_outline, l10n.driveRename, () => _rename(item)),
      if (!inTrash && item.canEdit && !item.isAttachment)
        (Icons.delete_outline, l10n.driveMoveToTrash, () => _run(() => _api.setTrashed(item.id, true), done: l10n.driveMovedToTrash)),
      if (inTrash && item.isOwner && !item.isAttachment)
        (Icons.restore, l10n.driveRestore, () => _run(() => _api.setTrashed(item.id, false), done: l10n.driveRestored)),
      if (inTrash && item.isOwner && !item.isAttachment) (Icons.delete_forever_outlined, l10n.driveDeleteForever, () => _deleteForever(item)),
    ];
    if (actions.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall)),
          const Divider(height: 1),
          for (final (icon, label, onTap) in actions)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.of(context).pop();
                onTap();
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = _inFolder ? _folders.last.name : l10n.drive;
    return PopScope(
      canPop: !_inFolder,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goUp();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: _uploadName == null && _busyMessage == null
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(28),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(_uploadName != null ? l10n.driveUploading(_uploadName!) : _busyMessage!,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: _uploadName != null ? _uploadProgress : null),
                      const SizedBox(height: 4),
                    ]),
                  ),
                ),
        ),
        floatingActionButton: _canAdd && _uploadName == null
            ? FloatingActionButton(onPressed: _showAddSheet, child: const Icon(Icons.add))
            : null,
        body: Column(children: [
          if (!_inFolder)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: SegmentedButton<DriveSection>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: DriveSection.my, label: Text(l10n.driveMyDrive)),
                  ButtonSegment(value: DriveSection.shared, label: Text(l10n.driveSharedWithMe)),
                  ButtonSegment(value: DriveSection.trash, label: Text(l10n.driveTrash)),
                ],
                selected: {_section},
                onSelectionChanged: (selection) => _openSection(selection.first),
              ),
            ),
          Expanded(child: RefreshIndicator(onRefresh: _load, child: _body(context))),
          if (_listing != null && _section == DriveSection.my && !_inFolder) _storage(context),
        ]),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listing = _listing;
    if (_loading && listing == null) return const Center(child: CircularProgressIndicator());
    if (_failed && listing == null) {
      return ListView(children: [
        const SizedBox(height: 120),
        Center(child: Text(l10n.driveLoadFailed)),
        const SizedBox(height: 12),
        Center(child: OutlinedButton(onPressed: _load, child: Text(l10n.tryAgain))),
      ]);
    }
    final items = listing?.items ?? const <DriveItem>[];
    if (items.isEmpty) {
      final message = _section == DriveSection.shared && !_inFolder
          ? l10n.driveEmptyShared
          : _section == DriveSection.trash && !_inFolder
              ? l10n.driveEmptyTrash
              : l10n.driveEmpty;
      return ListView(children: [
        const SizedBox(height: 120),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 32), child: Text(message, textAlign: TextAlign.center)),
      ]);
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final item = items[index];
        final subtitle = [
          if (!item.isFolder) DriveFormat.size(item.size),
          DriveFormat.date(item.updatedAt, locale),
          if (_section == DriveSection.shared && item.ownerName.isNotEmpty) item.ownerName,
        ].join(' · ');
        final inTrash = _section == DriveSection.trash && !_inFolder;
        return ListTile(
          leading: Icon(DriveFormat.icon(item), size: 32, color: item.isFolder ? Theme.of(context).colorScheme.primary : null),
          title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (item.linkToken != null) const Padding(padding: EdgeInsetsDirectional.only(end: 4), child: Icon(Icons.link, size: 18)),
            IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _showActions(item)),
          ]),
          onTap: inTrash
              ? () => _showActions(item)
              : item.isFolder
                  ? () => _openFolder(item)
                  : () => _openFile(item),
          onLongPress: () => _showActions(item),
        );
      },
    );
  }

  Widget _storage(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listing = _listing!;
    final used = DriveFormat.size(listing.storageUsed);
    final limit = listing.storageLimit;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (limit != null && limit > 0) ...[
            LinearProgressIndicator(value: (listing.storageUsed / limit).clamp(0, 1).toDouble()),
            const SizedBox(height: 6),
          ],
          Text(
            limit != null && limit > 0 ? l10n.driveStorageOf(used, DriveFormat.size(limit)) : l10n.driveStorageUsed(used),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ]),
      ),
    );
  }
}
