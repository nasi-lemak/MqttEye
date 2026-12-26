import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../core/formatters.dart';
import '../../l10n/l10n.dart';
import '../../models/connection_profile.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/keep_alive.dart';
import '../../services/mqtt_transport.dart';
import '../../services/profile_store.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import 'alerts_screen.dart';
import 'dashboard_tab.dart';
import 'diagnostics_screen.dart';
import 'profile_editor_screen.dart';
import 'publish_tab.dart';
import 'stream_tab.dart';
import 'subscriptions_screen.dart';
import 'tools_tab.dart';
import 'topic_tree_tab.dart';

/// Positions of the workspace destinations.
abstract final class WorkspaceTab {
  static const topics = 0;
  static const stream = 1;
  static const publish = 2;
  static const dashboard = 3;
  static const tools = 4;
}

/// Opens the workspace of [session], on [tab] or where it was left.
Future<void> openWorkspace(
  BuildContext context,
  BrokerSession session, {
  int? tab,
  bool replace = false,
}) {
  final route = MaterialPageRoute<void>(
    settings: RouteSettings(name: _routeName(session)),
    builder: (_) => SessionScreen(session: session, initialTab: tab),
  );
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

String _routeName(BrokerSession s) => 'workspace/${s.profile.id}';

/// Returns to the workspace of [session] from a screen above it, or opens it
/// when there is none. Call after changing `session.view`.
void returnToWorkspace(BuildContext context, BrokerSession session) {
  final nav = Navigator.of(context);
  var found = false;
  nav.popUntil((r) {
    if (r.settings.name == _routeName(session)) found = true;
    return found || r.isFirst;
  });
  if (!found) {
    nav.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: _routeName(session)),
        builder: (_) => SessionScreen(session: session),
      ),
    );
  }
}

/// The main workspace for one broker connection.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.session, this.initialTab});
  final BrokerSession session;

  /// A [WorkspaceTab]; null continues where the workspace was left.
  final int? initialTab;

  static const dashboardTab = WorkspaceTab.dashboard;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final _contentKey = GlobalKey();

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    if (widget.initialTab case final t?) session.view.tab = t;
    session.view.addListener(_viewChanged);
  }

  @override
  void dispose() {
    session.view.removeListener(_viewChanged);
    super.dispose();
  }

  void _viewChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final view = session.view;
    final tabs = [
      TopicTreeTab(session: session),
      StreamTab(session: session),
      PublishTab(session: session),
      DashboardTab(session: session),
      ToolsTab(session: session),
    ];
    final size = MediaQuery.sizeOf(context);
    // Phones on their side have no height to spare for a bar at the bottom.
    final wide = isWide(context) || size.height < 480 && size.width > 560;
    final canPause =
        !session.isReplay &&
        (view.tab == WorkspaceTab.topics || view.tab == WorkspaceTab.stream);

    final Widget content = IndexedStack(
      index: view.tab,
      children: [
        // Hidden tabs stop rebuilding on every incoming message.
        for (var i = 0; i < tabs.length; i++)
          TickerMode(enabled: i == view.tab, child: tabs[i]),
      ],
    );

    return KeepScreenOn(
      enabled: context.select<AppSettings, bool>((s) => s.keepScreenOn),
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          toolbarHeight: size.height < 480 ? 48 : null,
          title: BrokerTitle(session: session),
          actions: [
            _AlertsButton(session: session),
            if (canPause)
              IconButton(
                tooltip: view.pausedAt == null
                    ? context.l10n.pauseView
                    : context.l10n.resumeView,
                icon: Icon(
                  view.pausedAt == null ? Icons.pause : Icons.play_arrow,
                ),
                onPressed: () => view.pausedAt == null
                    ? view.pause(session.stream)
                    : view.resume(),
              ),
            if (!session.isReplay) _WorkspaceMenu(session: session),
          ],
        ),
        // Always a Row (rail only when wide) so the tabs' state survives
        // rotating or resizing across the tablet breakpoint.
        body: SafeArea(
          top: false,
          bottom: false,
          child: Row(
            children: [
              if (wide) ...[
                LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: view.tab,
                          onDestinationSelected: (i) => view.tab = i,
                          labelType: NavigationRailLabelType.all,
                          destinations: [
                            for (final (icon, selected, label) in _destinations(
                              context,
                            ))
                              NavigationRailDestination(
                                icon: Icon(icon),
                                selectedIcon: Icon(selected),
                                label: Text(label),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: KeyedSubtree(key: _contentKey, child: content),
              ),
            ],
          ),
        ),
        // Everything about the state of the connection stands at the bottom:
        // within reach, and without pushing the page down when it appears.
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SafeArea(
              top: false,
              bottom: wide,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // What comes and goes by itself is on top, so that the
                  // buttons below it stay where they are.
                  ListenableBuilder(
                    listenable: session,
                    builder: (context, _) => _ConnectionStrip(session: session),
                  ),
                  if (canPause && view.pausedAt != null)
                    StatusStrip(
                      icon: Icons.pause,
                      color: Theme.of(context).colorScheme.primary,
                      text: l10n.pausedAtStillReceiving(
                        Fmt.time(view.pausedAt!, millis: false),
                      ),
                      action: TextButton(
                        onPressed: view.resume,
                        child: Text(l10n.resume),
                      ),
                    ),
                  if (!session.isReplay) ...[
                    UnlockedBar(session: session),
                    AutomationBar(session: session),
                    _RecordingStrip(session: session),
                  ],
                ],
              ),
            ),
            if (!wide)
              MediaQuery.withClampedTextScaling(
                // Five labels share the width; larger text would wrap inside
                // the words. The icons carry tooltips and semantics.
                maxScaleFactor: 1.2,
                child: NavigationBarTheme(
                  data: NavigationBarTheme.of(context).copyWith(
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      final style = NavigationBarTheme.of(context)
                          .labelTextStyle
                          ?.resolve(states);
                      final scale = MediaQuery.textScalerOf(context).scale(1);
                      return size.width >= 360 * scale.clamp(1, 1.2)
                          ? style
                          : style?.copyWith(fontSize: 10);
                    }),
                  ),
                  child: NavigationBar(
                    selectedIndex: view.tab,
                    onDestinationSelected: (i) => view.tab = i,
                    destinations: [
                      for (final (icon, selected, label) in _destinations(
                        context,
                      ))
                        NavigationDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: label,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static List<(IconData, IconData, String)> _destinations(
    BuildContext context,
  ) => [
    (Icons.account_tree_outlined, Icons.account_tree, context.l10n.tabTopics),
    (
      Icons.format_list_bulleted,
      Icons.format_list_bulleted,
      context.l10n.tabStream,
    ),
    (Icons.send_outlined, Icons.send, context.l10n.tabPublish),
    (Icons.dashboard_outlined, Icons.dashboard, context.l10n.tabDashboard),
    (Icons.handyman_outlined, Icons.handyman, context.l10n.tabTools),
  ];
}

/// Broker name and state. Tapping it lists the other brokers.
class BrokerTitle extends StatelessWidget {
  const BrokerTitle({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final p = session.profile;
        final state = [
          if (session.isReplay) l10n.recording else stateLabel(session.state),
          if (p.isDemo) l10n.simulated,
        ].join(' · ');
        final small = MediaQuery.sizeOf(context).width < 420;
        final color = session.production
            ? context.colors.danger
            : theme.colorScheme.onSurfaceVariant;
        final style = theme.textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: session.production ? FontWeight.w600 : null,
        );
        final column = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (!session.isReplay)
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
            // Protection and state must both be readable, also on a small
            // screen: smaller rather than cut off.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                children: [
                  StatusDot(state: session.state, size: 8),
                  const SizedBox(width: 6),
                  if (session.production)
                    Text('${l10n.production} · ', style: style),
                  if (session.readOnly)
                    small
                        ? Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: Icon(
                              Icons.lock_outline,
                              size: 13,
                              color: color,
                              semanticLabel: l10n.readOnly,
                            ),
                          )
                        : Text('${l10n.readOnly} · ', style: style),
                  Text(state, style: style),
                ],
              ),
            ),
          ],
        );
        // The app bar has a fixed height; keep both lines inside it.
        final title = MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: column,
        );
        if (session.isReplay) return title;
        return Semantics(
          button: true,
          hint: context.l10n.switchBroker,
          child: InkWell(
            borderRadius: BorderRadius.circular(Corner.control),
            onTap: () => showBrokerSwitcher(context, session),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: title,
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet with every connection; the current one stays connected when
/// switching.
Future<void> showBrokerSwitcher(
  BuildContext context,
  BrokerSession current,
) async {
  final manager = context.read<SessionManager>();
  final profiles = context.read<ProfileStore>().profiles;
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.profile.name,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                SelectableText(
                  current.profile.uri,
                  style: AppTheme.mono(
                    ctx,
                    size: 13,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                ConnectionFlags(session: current),
              ],
            ),
          ),
          const Divider(),
          for (final p in profiles)
            if (p.id != current.profile.id)
              ListTile(
                leading: SizedBox(
                  width: 24,
                  child: Center(
                    child: StatusDot(
                      state:
                          manager.existing(p.id)?.state ??
                          SessionState.disconnected,
                    ),
                  ),
                ),
                title: Text(p.name, maxLines: 2),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.uri, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ProfileFlags(profile: p),
                  ],
                ),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ListTile(
            leading: const Icon(Icons.list),
            title: Text(ctx.l10n.allConnections),
            onTap: () => Navigator.pop(ctx, ''),
          ),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  if (picked.isEmpty) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    return;
  }
  final profile = context.read<ProfileStore>().byId(picked);
  if (profile == null) return;
  final next = manager.sessionFor(profile);
  if (next.state == SessionState.disconnected) next.connect();
  await openWorkspace(context, next, replace: true);
}

class _AlertsButton extends StatelessWidget {
  const _AlertsButton({required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      // Alerts live under Tools; the app bar only speaks up when one fired.
      final unseen = session.unseenAlerts;
      if (unseen == 0) return const SizedBox.shrink();
      return IconButton(
        tooltip: l10n.newAlertNewAlerts(unseen),
        icon: Badge(
          label: Text(unseen > 99 ? '99+' : '$unseen'),
          child: const Icon(Icons.notifications_active_outlined),
        ),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AlertsScreen(session: session, initialTab: 1),
          ),
        ),
      );
    },
  );
}

class _WorkspaceMenu extends StatelessWidget {
  const _WorkspaceMenu({required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (v) => _run(context, v),
      itemBuilder: (_) => [
        session.state == SessionState.disconnected
            ? PopupMenuItem(value: 'connect', child: Text(context.l10n.connect))
            : PopupMenuItem(
                value: 'disconnect',
                child: Text(context.l10n.disconnect),
              ),
        PopupMenuItem(
          value: 'subscriptions',
          child: Text(context.l10n.subscriptions),
        ),
        PopupMenuItem(
          value: 'record',
          child: Text(
            session.isRecording
                ? context.l10n.stopRecording
                : context.l10n.startRecording,
          ),
        ),
        if (!session.profile.isDemo)
          PopupMenuItem(
            value: 'edit',
            child: Text(context.l10n.editConnection),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'clear', child: Text(context.l10n.clearAllData)),
      ],
    );
  }

  Future<void> _run(BuildContext context, String v) async {
    switch (v) {
      case 'connect':
        await session.connect();
      case 'disconnect':
        await disconnectSafely(context, session);
      case 'subscriptions':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubscriptionsScreen(session: session),
          ),
        );
      case 'record':
        await toggleRecording(context, session);
      case 'edit':
        final saved = await Navigator.push<ConnectionProfile>(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileEditorScreen(profile: session.profile),
          ),
        );
        // It failed with the old settings; the new ones deserve a try.
        if (saved != null &&
            session.state == SessionState.disconnected &&
            session.error != null) {
          await session.connect();
        }
      case 'clear':
        final settings = context.read<AppSettings>();
        if (settings.confirmDestructive &&
            !await confirm(
              context,
              title: l10n.clearAllData2,
              message: l10n.removesTheTopicsMessagesAndStatistics,
              confirmLabel: l10n.clear,
              destructive: true,
            )) {
          return;
        }
        session.clearData();
    }
  }
}

/// Starts (after asking which topics) or stops recording.
Future<void> toggleRecording(
  BuildContext context,
  BrokerSession session,
) async {
  if (session.isRecording) {
    final info = await session.stopRecording();
    if (context.mounted && info != null) {
      showSnack(context, l10n.savedMessageMessagesFindThemUnder(info.messages));
    }
    return;
  }
  final dir = context.read<SessionManager>().recordingsDir;
  if (dir == null) return;
  final filter = TextEditingController(text: '#');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => DisposeWith(
      controllers: [filter],
      child: AlertDialog(
        title: Text(l10n.startRecording),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.writesEveryMessageToAFile),
              const SizedBox(height: 16),
              TextField(
                controller: filter,
                autocorrect: false,
                decoration: InputDecoration(labelText: l10n.onlyTopicsMatching),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.start),
          ),
        ],
      ),
    ),
  );
  final f = filter.text.trim().isEmpty ? '#' : filter.text.trim();
  if (ok != true || !context.mounted) return;
  final err = TopicMatcher.validateFilter(f);
  if (err != null) {
    showSnack(context, err, error: true);
    return;
  }
  try {
    await session.startRecording(dir, filter: f);
  } catch (e) {
    if (context.mounted) {
      showSnack(context, l10n.couldNotStartRecording(e), error: true);
    }
  }
}

class _RecordingStrip extends StatelessWidget {
  const _RecordingStrip({required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final r = session.recording;
      if (r == null) {
        final ended = session.notice;
        if (ended == null) return const SizedBox.shrink();
        return StatusStrip(
          icon: Icons.error_outline,
          color: context.colors.warning,
          text: ended,
          action: TextButton(
            onPressed: session.dismissNotice,
            child: const Text('OK'),
          ),
        );
      }
      return StatusStrip(
        icon: Icons.fiber_manual_record,
        color: context.colors.danger,
        text: l10n.recordingMessageMessages(
          r.filter == '#' ? '' : '${r.filter} ',
          r.messages,
          PayloadCodec.formatBytes(r.bytes),
        ),
        action: TextButton(
          onPressed: () => toggleRecording(context, session),
          child: Text(l10n.stop),
        ),
      );
    },
  );
}

/// Connection problems and what to do about them.
class _ConnectionStrip extends StatefulWidget {
  const _ConnectionStrip({required this.session});
  final BrokerSession session;

  @override
  State<_ConnectionStrip> createState() => _ConnectionStripState();
}

class _ConnectionStripState extends State<_ConnectionStrip> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.session.state == SessionState.reconnecting && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final theme = Theme.of(context);
    Widget button(String label, VoidCallback onPressed) =>
        TextButton(onPressed: onPressed, child: Text(label));
    void edit() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileEditorScreen(profile: s.profile),
      ),
    );

    if (s.isReplay) {
      return StatusStrip(
        icon: Icons.history,
        color: theme.colorScheme.outline,
        text: l10n.recordingWithMessageMessagesNotConnected(s.streamLength),
      );
    }
    if (s.connectionOutdated) {
      return StatusStrip(
        icon: Icons.settings_ethernet,
        color: theme.colorScheme.primary,
        text: l10n.theChangedConnectionSettingsApplyAfter,
        action: button(l10n.reconnect, s.reconnectWithNewSettings),
      );
    }
    if (s.isBehind) {
      return StatusStrip(
        icon: Icons.speed,
        color: context.colors.warning,
        text: l10n.moreMessagesArriveThanThisDevice,
      );
    }
    if (s.state != SessionState.connected && s.keepsDropping) {
      return StatusStrip(
        icon: Icons.people_outline,
        color: context.colors.warning,
        text: s.clientIdTaken
            ? l10n.anotherClientConnectedWithTheClient(
                s.connectedClientId ?? '',
              )
            : l10n.theBrokerKeepsClosingThisConnection(
                s.connectedClientId ?? '',
              ),
        action: button(l10n.useANewId, s.useNewClientId),
      );
    }
    switch (s.state) {
      case SessionState.connected:
      case SessionState.connecting:
        return const SizedBox(width: double.infinity);
      case SessionState.reconnecting:
        final at = s.nextReconnectAt;
        final secs = at == null
            ? 0
            : (at.difference(DateTime.now()).inMilliseconds / 1000).ceil();
        return StatusStrip(
          icon: Icons.sync_problem,
          color: context.colors.warning,
          text:
              '${secs <= 0 ? l10n.reconnecting : l10n.connectionLostCouldNotConnectTrying(s.offlineSince == null ? 'no' : 'yes', secs)}'
              '${s.error == null ? '' : ' ${s.error}'}',
          action: button(l10n.now, s.reconnectNow),
        );
      case SessionState.disconnected:
        if (s.error case final error?) {
          return StatusStrip(
            icon: Icons.error_outline,
            color: context.colors.danger,
            text: '$error${_advice(s.failure)}',
            action: Wrap(
              children: [
                if (s.failure == ConnectFailure.authentication ||
                    s.failure == ConnectFailure.clientId)
                  button(l10n.edit, edit)
                else if (!s.profile.isDemo)
                  button(
                    l10n.diagnose,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DiagnosticsScreen(profile: s.profile),
                      ),
                    ),
                  ),
                button(l10n.retry, s.connect),
              ],
            ),
          );
        }
        return StatusStrip(
          icon: Icons.cloud_off_outlined,
          color: theme.colorScheme.outline,
          text: s.tree.topicCount == 0
              ? l10n.notConnected2
              : l10n.notConnectedShowingTheLastValues,
          action: button(l10n.connect, s.connect),
        );
    }
  }

  static String _advice(ConnectFailure? f) => switch (f) {
    ConnectFailure.authentication => l10n.checkTheUsernameAndPasswordSome,
    ConnectFailure.clientId => l10n.tryAnotherClientId,
    ConnectFailure.protocol => l10n.tryTheOtherMqttVersion,
    _ => '',
  };
}
