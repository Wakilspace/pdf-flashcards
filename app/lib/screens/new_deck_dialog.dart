import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/card_api.dart';
import '../data/dialog_settings.dart';
import '../data/offline_cards.dart';
import '../data/sample_decks.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../widgets/segments.dart';

/// Closes with the new Deck, or with nothing if cancelled.
class NewDeckDialog extends StatefulWidget {
  const NewDeckDialog({super.key, this.api, this.settings});

  /// Replaced in tests.
  final CardApi? api;
  final DialogSettings? settings;

  @override
  State<NewDeckDialog> createState() => _NewDeckDialogState();
}

class _NewDeckDialogState extends State<NewDeckDialog> {
  static const _maxPdfBytes = 4 * 1024 * 1024;

  late final _api = widget.api ?? CardApi();
  late final _settings = widget.settings ?? DialogSettings();
  final _notes = TextEditingController();
  final _code = TextEditingController();

  /// Turns true when the server asks for a code, and stays so.
  bool _needsCode = false;

  bool _offline = false;

  /// Pasting notes, rather than the PDF (online) or sample decks (offline).
  bool _pasting = false;
  ({String name, Uint8List bytes})? _pdf;
  int _count = 10;
  bool _busy = false;
  ApiException? _error;
  final _errorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final saved = await _settings.load();
    if (!mounted) return;
    setState(() {
      _code.text = saved.code;
      _offline = saved.offline;
    });
  }

  @override
  void dispose() {
    _api.close();
    _notes.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _ready =>
      !_busy &&
      (_offline || !_needsCode || _code.text.trim().isNotEmpty) &&
      (_pasting ? _notes.text.trim().isNotEmpty : _pdf != null);

  void _setOffline(bool offline) {
    setState(() {
      _offline = offline;
      _error = null;
    });
    _settings.saveOffline(offline);
  }

  void _makeOffline() {
    final cards = cardsFromNotes(_notes.text, _count);
    if (cards.isEmpty) {
      return _showError(
        const ApiException(
          'No clear definitions found. Offline cards need lines like '
          '"Osmosis: the movement of water through a membrane", or sentences '
          'like "Osmosis is the movement of water through a membrane."',
        ),
      );
    }
    Navigator.pop(context, Deck(id: newId(), title: 'My notes', cards: cards));
  }

  Future<void> _pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (file == null) return;
      final size = await file.length();
      if (size != null && size > _maxPdfBytes) {
        return _showError(
          const ApiException('That PDF is over 4 MB. Try a smaller file.'),
        );
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pdf = (name: file.name, bytes: bytes);
        _error = null;
      });
    } catch (_) {
      _showError(const ApiException("That file couldn't be opened."));
    }
  }

  void _showError(ApiException error) {
    if (!mounted) return;
    setState(() {
      _error = error;
      if (error.needsCode) _needsCode = true;
    });
    // On a small screen the message may be below the fold.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_errorKey.currentContext case final context?) {
        Scrollable.ensureVisible(context, alignment: 1);
      }
    });
  }

  Future<void> _generate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    _api.accessCode = _code.text.trim();
    try {
      final deck = _pasting
          ? await _api.fromNotes(_notes.text, _count)
          : await _api.fromPdf(_pdf!.bytes, _count);
      if (_needsCode) await _settings.saveCode(_api.accessCode);
      // A cancelled dialog stays mounted while it fades out. Popping again then
      // would close the home screen.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.pop(context, deck);
      }
    } on ApiException catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(
      'New deck',
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    ),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IgnorePointer(ignoring: _busy, child: _choices()),
            const SizedBox(height: 14),
            if (_pasting) ...[_notesField(), ..._cardCount()],
            if (!_pasting && !_offline) ...[_pdfArea(), ..._cardCount()],
            if (!_pasting && _offline) ..._samples(),
            if (_needsCode && !_offline) _codeField(),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Reading your notes and writing cards. This can take up to a minute.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            if (_error case final error?) _errorArea(error),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      if (!_offline || _pasting)
        FilledButton(
          onPressed: !_ready
              ? null
              : _offline
              ? _makeOffline
              : _generate,
          child: const Text('Make flashcards'),
        ),
    ],
  );

  Widget _choices() {
    final icons = hasWidth(context, 560);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Segments(
          segments: [
            (label: 'Online (AI)', icon: icons ? LucideIcons.sparkles : null),
            (label: 'Offline', icon: icons ? LucideIcons.wifiOff : null),
          ],
          selected: _offline ? 1 : 0,
          onSelect: (i) => _setOffline(i == 1),
        ),
        const SizedBox(height: 8),
        Text(
          _offline
              ? 'Works without internet or AI. Cards made from notes are simpler than AI ones. PDFs need Online.'
              : 'AI reads your PDF or notes and writes the cards.',
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 14),
        Segments(
          segments: [
            _offline
                ? (
                    label: 'Sample decks',
                    icon: icons ? LucideIcons.layers : null,
                  )
                : (
                    label: 'Upload PDF',
                    icon: icons ? LucideIcons.upload : null,
                  ),
            (label: 'Paste notes', icon: icons ? LucideIcons.fileText : null),
          ],
          selected: _pasting ? 1 : 0,
          onSelect: (i) => setState(() {
            _pasting = i == 1;
            _error = null;
          }),
        ),
      ],
    );
  }

  Widget _errorArea(ApiException error) => Column(
    key: _errorKey,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.redFill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Semantics(
          liveRegion: true,
          child: Text(
            error.message,
            style: const TextStyle(fontSize: 13, color: AppColors.red),
          ),
        ),
      ),
      if (error.unavailable || error.needsCode)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: OutlinedButton.icon(
            onPressed: () => _setOffline(true),
            icon: const Icon(LucideIcons.wifiOff, size: 16),
            label: const Text('Use offline instead'),
          ),
        ),
    ],
  );

  Widget _codeField() => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TextField(
      controller: _code,
      enabled: !_busy,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) {
        if (_ready) _generate();
      },
      decoration: const InputDecoration(
        labelText: 'Access code',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Needed to make decks with AI',
      ),
    ),
  );

  Widget _notesField() => TextField(
    controller: _notes,
    enabled: !_busy,
    minLines: 7,
    maxLines: 7,
    onChanged: (_) => setState(() {}),
    decoration: const InputDecoration(hintText: 'Paste your notes here'),
  );

  List<Widget> _cardCount() => [
    const SizedBox(height: 18),
    Text(
      'Up to $_count cards',
      style: const TextStyle(fontWeight: FontWeight.w500),
    ),
    Slider(
      value: _count.toDouble(),
      min: 5,
      max: 20,
      divisions: 15,
      label: '$_count',
      onChanged: _busy
          ? null
          : (value) => setState(() => _count = value.round()),
    ),
  ];

  List<Widget> _samples() => [
    for (final sample in sampleDecks)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context, sample.create()),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            minimumSize: const Size(0, 60),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sample.title),
                    const SizedBox(height: 3),
                    Text(
                      '${sample.subject} • ${sample.size} cards',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.plus, size: 16, color: AppColors.muted),
            ],
          ),
        ),
      ),
  ];

  Widget _pdfArea() => Semantics(
    button: true,
    child: Material(
      color: AppColors.page,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _busy ? null : _pickPdf,
        child: SizedBox(
          width: double.infinity,
          height: 168,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _pdf == null ? LucideIcons.upload : LucideIcons.fileText,
                size: 24,
                color: AppColors.muted,
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _pdf?.name ?? 'Choose a PDF',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _pdf == null
                    ? 'Up to 4 MB'
                    : '${isTouch ? 'Tap' : 'Click'} to choose another',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
