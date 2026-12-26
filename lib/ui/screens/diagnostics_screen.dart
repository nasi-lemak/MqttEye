import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/connection_profile.dart';
import '../../services/diagnostics.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'profile_editor_screen.dart';
import '../../l10n/l10n.dart';

/// Step-by-step connection check with explanations.
class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({
    super.key,
    required this.profile,
    this.diagnostics,
    this.fromEditor = false,
  });

  /// Opened from the editor, which is still there underneath.
  final bool fromEditor;

  final ConnectionProfile profile;

  /// Injected for tests; created from [profile] otherwise.
  final ConnectionDiagnostics? diagnostics;

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  late final ConnectionDiagnostics _diag =
      widget.diagnostics ??
      ConnectionDiagnostics(
        widget.profile,
        clientIdInUse: () => context.read<SessionManager>().usesClientId(
          widget.profile.clientId,
        ),
      );

  @override
  void initState() {
    super.initState();
    _diag.run();
  }

  @override
  void dispose() {
    _diag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.connectionCheck),
        actions: [
          ListenableBuilder(
            listenable: _diag,
            builder: (context, _) => PopupMenuButton<bool>(
              tooltip: l10n.copyReport,
              icon: const Icon(Icons.copy_all_outlined),
              enabled: _diag.finished,
              onSelected: (full) => copyToClipboard(
                context,
                _diag.report(includeAddress: full),
                what: full
                    ? l10n.reportCopiedWithAddresses
                    : l10n.reportCopiedAddressesHidden,
              ),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: false,
                  child: Text(l10n.copyReportAddressesHidden),
                ),
                PopupMenuItem(
                  value: true,
                  child: Text(l10n.copyReportWithAddresses),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _diag,
        builder: (context, _) => CenteredList(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              widget.profile.name.isEmpty
                  ? widget.profile.uri
                  : widget.profile.name,
              style: theme.textTheme.titleMedium,
            ),
            Text(
              '${widget.profile.uri} · MQTT ${widget.profile.version.label}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            ProfileFlags(
              profile: widget.profile,
              production: widget.profile.production,
              readOnly: widget.profile.readOnly,
            ),
            const SizedBox(height: 12),
            if (_diag.finished)
              _Summary(
                passed: _diag.passed,
                inconclusive: _diag.inconclusive,
                notPublished:
                    widget.profile.readOnly || widget.profile.production,
              ),
            for (final s in _diag.steps) _StepTile(step: s),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_diag.finished && !_diag.passed && !_diag.inconclusive)
                  FilledButton.icon(
                    onPressed: () => widget.fromEditor
                        ? Navigator.pop(context)
                        : Navigator.pushReplacement(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProfileEditorScreen(profile: widget.profile),
                            ),
                          ),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.editConnection),
                  ),
                FilledButton.tonalIcon(
                  onPressed: _diag.running ? null : _diag.run,
                  icon: const Icon(Icons.refresh),
                  label: Text(_diag.running ? l10n.checking : l10n.runAgain),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.passed,
    required this.inconclusive,
    required this.notPublished,
  });

  /// The last step was left out.
  final bool notPublished;
  final bool passed;
  final bool inconclusive;

  @override
  Widget build(BuildContext context) {
    final color = inconclusive
        ? context.colors.warning
        : passed
        ? context.colors.success
        : context.colors.danger;
    return Card(
      color: color.withValues(alpha: 0.12),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          inconclusive
              ? Icons.warning_amber_rounded
              : passed
              ? Icons.check_circle
              : Icons.error_outline,
          color: color,
        ),
        title: Text(
          inconclusive
              ? l10n.checkInconclusive
              : passed
              ? l10n.connectionWorks
              : l10n.connectionFailed,
        ),
        subtitle: Text(
          inconclusive
              ? l10n.checkInconclusiveDetail
              : passed
              ? (notPublished
                    ? l10n.connectingWorksPublishingNotTried
                    : l10n.allChecksPassedWarningsIfAny)
              : l10n.seeTheFailedStepBelowFor,
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step});
  final DiagStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final (icon, color) = switch (step.status) {
      StepStatus.pending => (Icons.radio_button_unchecked, muted),
      StepStatus.running => (Icons.more_horiz, theme.colorScheme.primary),
      StepStatus.ok => (Icons.check_circle, context.colors.success),
      StepStatus.warning => (
        Icons.warning_amber_rounded,
        context.colors.warning,
      ),
      StepStatus.failed => (Icons.cancel, context.colors.danger),
      StepStatus.skipped => (Icons.remove_circle_outline, muted),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: step.status == StepStatus.running
                ? const Padding(
                    padding: EdgeInsets.all(3),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: step.status == StepStatus.skipped
                              ? muted
                              : null,
                        ),
                      ),
                    ),
                    if (step.elapsed != null)
                      Text(
                        '${step.elapsed!.inMilliseconds} ms',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                        ),
                      ),
                  ],
                ),
                for (final d in step.details)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SelectableText(
                      d,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ),
                if (step.hint != null)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline, size: 16, color: color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            step.hint!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
