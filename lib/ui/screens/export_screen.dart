import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/redactor.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../../l10n/l10n.dart';

/// Lets the user see what will leave the app, and decide whether sensitive
/// information may be part of it.
///
/// Starts with everything sensitive hidden, every time: sharing the original
/// is a choice for this one file.
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.source,
    required this.formats,
    this.copy = false,
    this.note,
    this.directory,
    this.onDone,
  });

  final ExportSource source;

  /// The user picks when there is more than one.
  final List<ExportFormat> formats;

  /// Copies the text to the clipboard instead of sharing a file.
  final bool copy;

  /// What the export does not contain.
  final String? note;

  /// Where files are written; the temporary directory unless testing.
  final Directory? directory;

  /// Called instead of the share sheet (tests).
  final void Function(PreparedExport export)? onDone;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _hide = true;
  late ExportFormat _format = widget.formats.first;
  late final Set<Sensitive> _kinds = {...const RedactionOptions().kinds};
  bool _hideBroker = true;
  final _words = TextEditingController();
  Timer? _typing;

  PreparedExport? _ready;
  Object? _error;
  int _run = 0;
  bool _showOthers = false;

  /// What was found with everything switched on, so that a kind that is
  /// switched off still says how often it occurs.
  Map<Sensitive, int>? _foundAll;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _typing?.cancel();
    _words.dispose();
    super.dispose();
  }

  List<String> get _wordList => [
    for (final w in _words.text.split(RegExp(r'[,，、\n]')))
      if (w.trim().isNotEmpty) w.trim(),
  ];

  Future<void> _prepare() async {
    _typing?.cancel();
    final run = ++_run;
    // Superseded, and possibly with less hidden than the user now wants.
    _discard(_ready);
    setState(() {
      _ready = null;
      _error = null;
    });
    try {
      final e = await Exporter.prepare(
        widget.source,
        format: _format,
        options: _hide
            ? RedactionOptions(
                kinds: {..._kinds},
                words: _wordList,
                hideBroker: _hideBroker,
              )
            : null,
        directory: widget.directory,
      );
      // A choice made meanwhile started another run.
      if (!mounted || run != _run) return _discard(e);
      setState(() {
        _ready = e;
        _foundAll ??= e.found;
      });
    } catch (e) {
      if (mounted && run == _run) setState(() => _error = e);
    }
  }

  void _discard(PreparedExport? e) {
    if (e == null || e.path == widget.source.recording?.file.path) return;
    File(e.path).delete().ignore();
  }

  Future<void> _send() async {
    final e = _ready!;
    if (widget.onDone case final done?) return done(e);
    if (widget.copy) {
      final text = await File(e.path).readAsString();
      if (!mounted) return;
      await copyToClipboard(
        context,
        text,
        what: e.redacted
            ? l10n.copiedWithSensitiveInformationHidden
            : l10n.copiedAsReceived,
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    await Exporter.share(e);
  }

  static String kindName(Sensitive k) => switch (k) {
    Sensitive.secrets => l10n.passwordsTokensAndKeys,
    Sensitive.personal => l10n.peopleAndAccounts,
    Sensitive.location => l10n.placesAndCoordinates,
    Sensitive.network => l10n.ipMacAndNetworkNames,
    Sensitive.deviceIds => l10n.serialNumbersAndDeviceIds,
    Sensitive.custom => l10n.yourOwnWords,
    Sensitive.unreadable => l10n.binaryContentThatCannotBeChecked,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final e = _ready;
    final samples = e == null
        ? const <ExportSample>[]
        : _showOthers || e.changed == 0
        ? e.otherSamples
        : e.changedSamples;
    final original = !_hide;
    final risky = original && e != null && e.changed > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.copy ? l10n.copyBranch : l10n.shareMessages),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: RadioGroup<bool>(
              groupValue: _hide,
              onChanged: (v) {
                _hide = v!;
                _prepare();
              },
              child: Column(
                children: [
                  RadioListTile(
                    value: true,
                    title: Text(l10n.hideSensitiveInformation),
                    subtitle: Text(l10n.passwordsPeoplePlacesAndAddressesAre),
                  ),
                  RadioListTile(
                    value: false,
                    title: Text(l10n.original),
                    subtitle: Text(
                      l10n.everythingAsReceivedIncludingAnythingSensitive,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_hide)
            SliverToBoxAdapter(
              child: ExpansionTile(
                title: Text(l10n.whatToHide),
                childrenPadding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final k in Sensitive.values)
                    if (k != Sensitive.custom)
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(kindName(k)),
                        secondary: Text(switch ((e?.found ?? const {})[k] ??
                            (_foundAll ?? const {})[k]) {
                          null => '',
                          final n => l10n.found(n),
                        }, style: muted),
                        value: _kinds.contains(k),
                        onChanged: (v) {
                          v! ? _kinds.add(k) : _kinds.remove(k);
                          _prepare();
                        },
                      ),
                  if (!widget.source.nameIsTopic)
                    CheckboxListTile(
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(l10n.connectionNameAndBrokerAddress),
                      value: _hideBroker,
                      onChanged: (v) {
                        _hideBroker = v!;
                        _prepare();
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: TextField(
                      controller: _words,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.alsoHideTheseWords,
                        hintText: l10n.customerNameSiteRecipe,
                        helperText: l10n.separatedByCommasAlsoMatchesTopic,
                        helperMaxLines: 3,
                      ),
                      onChanged: (_) {
                        _typing?.cancel();
                        // Nothing may be shared before the new words count.
                        _discard(_ready);
                        setState(() => _ready = null);
                        _typing = Timer(
                          const Duration(milliseconds: 500),
                          _prepare,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          if (widget.formats.length > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(child: Text(l10n.format)),
                    SegmentedButton<ExportFormat>(
                      showSelectedIcon: false,
                      segments: [
                        for (final f in widget.formats)
                          ButtonSegment(
                            value: f,
                            label: Text(f.extension.toUpperCase()),
                          ),
                      ],
                      selected: {_format},
                      onSelectionChanged: (v) {
                        _format = v.first;
                        _prepare();
                      },
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: _error != null
                ? StatusStrip(
                    icon: Icons.error_outline,
                    color: context.colors.danger,
                    text: _error is FileSystemException
                        ? l10n.theFileCouldNotBeWritten
                        : l10n.thisCouldNotBePrepared(_error!),
                  )
                : e == null
                ? LinearProgressIndicator(
                    semanticsLabel: l10n.lookingForSensitiveInformation,
                  )
                : StatusStrip(
                    icon: risky
                        ? Icons.warning_amber
                        : original
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: risky
                        ? context.colors.danger
                        : theme.colorScheme.primary,
                    text: _summary(e),
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_hide) ...[
                    // As important as the result above it.
                    Text(l10n.theSearchCanMissThingsLook),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    [
                      l10n.messagesInTheAppAndRecordings,
                      ?widget.note,
                    ].join(' '),
                    style: muted,
                  ),
                ],
              ),
            ),
          ),
          if (e != null && e.changed > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (others, label, n) in [
                      (false, l10n.withFindings, e.changed),
                      (true, l10n.withoutFindings, e.messages - e.changed),
                    ])
                      ChoiceChip(
                        label: Text('$label ($n)'),
                        showCheckmark: false,
                        selected: _showOthers == others,
                        onSelected: (_) => setState(() => _showOthers = others),
                      ),
                  ],
                ),
              ),
            ),
          SliverList.separated(
            itemCount: samples.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => _SampleRow(samples[i]),
          ),
          if (e != null && samples.length >= Exporter.maxSamples)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.thePreviewEndsHereTheFile(e.messages),
                  style: muted,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: original ? theme.colorScheme.error : null,
              foregroundColor: original ? theme.colorScheme.onError : null,
            ),
            onPressed: e == null ? null : _send,
            icon: Icon(widget.copy ? Icons.copy : Icons.ios_share),
            label: Text(switch ((widget.copy, original)) {
              (false, false) => l10n.shareRedactedCopy,
              (false, true) => l10n.shareOriginal,
              (true, false) => l10n.copyRedacted,
              (true, true) => l10n.copyOriginal,
            }),
          ),
        ),
      ),
    );
  }

  String _summary(PreparedExport e) {
    if (e.changed == 0) {
      return _hide
          ? l10n.nothingSensitiveWasFoundInMessage(e.messages)
          : l10n.noSensitiveInformationWasRecognisedIn(e.messages);
    }
    return _hide
        ? l10n.hiddenInOfMessages(e.changed, e.messages)
        : l10n.sensitiveInformationInOfMessagesWill(e.changed, e.messages);
  }
}

class _SampleRow extends StatelessWidget {
  const _SampleRow(this.sample);
  final ExportSample sample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mono = AppTheme.mono(context, size: 12);
    final before = mono.copyWith(color: theme.colorScheme.onSurfaceVariant);
    Widget line(String label, String text, TextStyle style, int maxLines) =>
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(52),
              child: Text(label, style: theme.textTheme.labelSmall),
            ),
            Expanded(
              child: Text(
                text,
                style: style,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
    final changed = sample.payloadBefore != null || sample.topicBefore != null;
    return InkWell(
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sample.topic, style: AppTheme.mono(context, size: 13)),
            const SizedBox(height: 4),
            if (changed) ...[
              line(
                l10n.before,
                [
                  ?sample.topicBefore,
                  sample.payloadBefore ?? sample.payload,
                ].join('  '),
                before,
                3,
              ),
              const SizedBox(height: 2),
              line(l10n.after, sample.payload, mono, 4),
            ] else
              Text(
                sample.payload,
                style: mono,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            if (sample.similar > 0) ...[
              const SizedBox(height: 2),
              Text(l10n.similarMessages(sample.similar), style: before),
            ],
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      builder: (ctx, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SelectableText(sample.topic, style: AppTheme.mono(ctx, size: 14)),
          const SizedBox(height: 12),
          SelectableText(sample.payload, style: AppTheme.mono(ctx, size: 13)),
          if (sample.payloadBefore != null || sample.topicBefore != null) ...[
            SectionHeader(
              l10n.before,
              padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
            ),
            if (sample.topicBefore case final t?)
              SelectableText(t, style: AppTheme.mono(ctx, size: 13)),
            SelectableText(
              sample.payloadBefore ?? sample.payload,
              style: AppTheme.mono(ctx, size: 13),
            ),
          ],
        ],
      ),
    ),
  );
}
