import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/broker_address.dart';
import '../../core/cert_check.dart';
import '../../core/cert_files.dart';
import '../../core/topic_matcher.dart';
import '../../models/broker_presets.dart';
import '../../models/connection_profile.dart';
import '../../services/profile_store.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'terms_screen.dart';
import 'diagnostics_screen.dart';
import 'session_screen.dart';
import 'subscriptions_screen.dart';
import '../../l10n/l10n.dart';

/// Create or edit a connection profile.
class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key, this.profile});

  /// Profile to edit, or null to create a new one.
  final ConnectionProfile? profile;

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final ConnectionProfile p;
  late final bool _isNew;
  bool _showPassword = false;

  static const _colors = [
    0xFF3F7CF4,
    0xFF2BB673,
    0xFFF5A623,
    0xFFE5484D,
    0xFF7B61FF,
    0xFF00B8D9,
    0xFFFF6F91,
    0xFF8D6E63,
    0xFF607D8B,
  ];

  late final _host = TextEditingController(text: p.host);
  late final _user = TextEditingController(text: p.username);
  late final _pass = TextEditingController(text: p.password);
  late final _path = TextEditingController(text: p.wsPath);
  late final _port = TextEditingController(text: '${p.port}');
  final _connection = ExpansibleController();
  final _tls = ExpansibleController();
  final _will = ExpansibleController();
  bool _dirty = false;
  bool _saving = false;

  void _change(VoidCallback f) => setState(() {
    f();
    _dirty = true;
  });

  /// Takes a pasted URL such as `mqtts://user:pw@host:8883` apart.
  void _hostChanged(String text) {
    // Typed letter by letter it is taken apart when saving; doing it now
    // would cut the host short.
    final pasted = text.length - _lastHost.length > 6;
    _lastHost = text;
    if (!pasted || !text.contains('://')) return;
    final a = BrokerAddress.parse(text);
    if (a != null) _applyAddress(a);
  }

  String _lastHost = '';

  void _applyAddress(BrokerAddress a) => _change(() {
    if (a.protocol case final x?) p.protocol = x;
    _port.text = '${a.port ?? p.protocol.defaultPort}';
    if (a.path case final x?) _path.text = x;
    if (a.username case final x?) _user.text = x;
    if (a.password case final x?) _pass.text = x;
    _host.text = a.host;
    _lastHost = a.host;
  });

  @override
  void initState() {
    super.initState();
    _isNew = widget.profile == null;
    p = widget.profile?.copy() ?? (ConnectionProfile()..name = '');
    _lastHost = p.host;
  }

  void _setProtocol(MqttProtocol proto) => _change(() {
    // Follow the protocol's default port unless it was changed by hand.
    final port = int.tryParse(_port.text);
    if (port == null ||
        port == 8080 ||
        port == 8081 ||
        MqttProtocol.values.any((x) => x.defaultPort == port)) {
      _port.text = '${proto.defaultPort}';
    }
    p.protocol = proto;
  });

  /// A URL that was typed rather than pasted.
  void _takeUrlApart() {
    if (BrokerAddress.parse(_host.text) case final a?
        when a.host != _host.text.trim().toLowerCase()) {
      _applyAddress(a);
    }
  }

  /// Copies the form into [p]. False (with the problems marked and their
  /// sections opened) when something is wrong.
  bool _collect() {
    _takeUrlApart();
    final form = _form.currentState!;
    if (!form.validate()) {
      for (final c in [_connection, _tls, _will]) {
        try {
          c.expand();
        } catch (_) {
          // That section is not on screen.
        }
      }
      showSnack(context, l10n.checkTheMarkedFields, error: true);
      return false;
    }
    form.save();
    p
      ..host = _host.text.trim()
      ..port = int.tryParse(_port.text.trim()) ?? p.port
      ..wsPath = _path.text.trim()
      ..username = _user.text
      ..password = _pass.text
      ..caCertPem = _ca.text.trim()
      ..clientCertPem = _cert.text.trim()
      ..clientKeyPem = _key.text.trim();
    return true;
  }

  Future<void> _save({bool connect = false}) async {
    if (_saving || !_collect()) return;
    _saving = true;
    // A name taken from the address follows it.
    final was = widget.profile;
    final named =
        was != null &&
        p.name == was.name &&
        was.host != p.host &&
        (p.name == was.host || p.name == '${was.host}:${was.port}');
    if (p.name.trim().isEmpty || named) {
      final taken = context.read<ProfileStore>().profiles.any(
        (o) => o.id != p.id && o.name == p.host,
      );
      p.name = taken ? '${p.host}:${p.port}' : p.host;
    }
    final manager = connect ? context.read<SessionManager>() : null;
    final stored = await context.read<ProfileStore>().save(p);
    if (!mounted) return;
    setState(() => _dirty = false);
    if (!stored) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.passwordNotSaved),
          content: Text(l10n.theSecureStorageOfThisDevice),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (!mounted) return;
    }
    if (manager == null) {
      Navigator.pop(context, p);
      return;
    }
    final session = manager.sessionFor(p);
    session.connect();
    await openWorkspace(context, session, replace: true);
  }

  /// Checks the connection as currently entered, without saving.
  void _test() {
    if (!_collect()) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DiagnosticsScreen(profile: p.copy(), fromEditor: true),
      ),
    );
  }

  Future<void> _leave() async {
    if (await confirm(
          context,
          title: l10n.discardChanges,
          message: l10n.whatYouEnteredHereIsNot,
          confirmLabel: l10n.discard,
          destructive: true,
        ) &&
        mounted) {
      setState(() => _dirty = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? l10n.newConnection : l10n.editConnection),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              8 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Row(
                  children: [
                    if (_isNew) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _save,
                          child: Text(l10n.save),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _save(connect: _isNew),
                        child: Text(_isNew ? l10n.connect : l10n.save),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: Form(
          key: _form,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: CenteredList(
            lazy: false,
            key: ValueKey(_formVersion),
            padding: const EdgeInsets.only(bottom: 32, top: 8),
            children: [
              if (_isNew) ..._presetSection(context),
              ..._brokerFields(context),
              SectionHeader(l10n.signIn),
              ..._authFields(context),
              SectionHeader(l10n.safety),
              SwitchListTile(
                title: Text(l10n.readOnly),
                subtitle: Text(l10n.neverPublishOnThisConnectionFrom),
                value: p.readOnly,
                onChanged: (v) => _change(() => p.readOnly = v),
              ),
              SwitchListTile(
                title: Text(l10n.productionBroker),
                subtitle: Text(l10n.markedInRedAndPublishingAsks),
                value: p.production,
                onChanged: (v) => _change(() => p.production = v),
              ),
              const SizedBox(height: 8),
              const Divider(),
              if (p.protocol.isSecure)
                _section(l10n.certificates, _tlsSummary, _tls, _tlsSection()),
              _section(
                l10n.subscriptions,
                p.subscriptions.isEmpty
                    ? l10n.noneNothingWillBeReceived
                    : p.subscriptions
                          .where((s) => s.enabled)
                          .map((s) => s.filter)
                          .join(', '),
                null,
                _subscriptions(context),
              ),
              _section(
                l10n.protocolAndSession,
                l10n.mqttClientId(
                  p.version.label,
                  '${p.clientId}${p.appendRandomSuffix ? '…' : ''}',
                ),
                _connection,
                _protocolFields(context),
              ),
              _section(
                l10n.lastWill,
                p.will.enabled ? p.will.topic : l10n.off,
                _will,
                _willFields(context),
              ),
              _section(l10n.colour, l10n.shownInTheList, null, [
                _pad(_colorPicker(theme)),
              ]),
              const SizedBox(height: 12),
              _pad(
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _test,
                    icon: const Icon(Icons.network_check, size: 18),
                    label: Text(l10n.checkConnection),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(
    String title,
    String summary,
    ExpansibleController? controller,
    List<Widget> children,
  ) => ExpansionTile(
    controller: controller,
    maintainState: true,
    shape: const Border(),
    title: Text(title),
    subtitle: Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis),
    childrenPadding: const EdgeInsets.only(bottom: 8),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );

  static Map<MqttProtocol, String> get _protocolLabels => {
    MqttProtocol.tcp: l10n.mqttNotEncrypted,
    MqttProtocol.tls: l10n.mqttWithTls,
    MqttProtocol.ws: l10n.websocketNotEncrypted,
    MqttProtocol.wss: l10n.websocketWithTls,
  };

  List<Widget> _brokerFields(BuildContext context) {
    final theme = Theme.of(context);
    return [
      SectionHeader(l10n.broker),
      _pad(
        Focus(
          canRequestFocus: false,
          onFocusChange: (inside) {
            if (!inside) _takeUrlApart();
          },
          child: TextFormField(
            controller: _host,
            decoration: InputDecoration(
              labelText: l10n.hostOrUrl,
              hintText: 'broker.example.com',
            ),
            keyboardType: TextInputType.url,
            autocorrect: false,
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return l10n.enterTheNameOrIpAddress;
              if (t.contains('://')) return l10n.thisAddressWasNotUnderstood;
              if (t.contains(RegExp(r'[\s/@]')) ||
                  ':'.allMatches(t).length == 1) {
                return l10n.onlyTheHostNameOrIp;
              }
              return null;
            },
            onChanged: _hostChanged,
          ),
        ),
      ),
      _pad(
        DropdownButtonFormField<MqttProtocol>(
          style: Theme.of(context).textTheme.bodyLarge,
          key: ValueKey(p.protocol),
          initialValue: p.protocol,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.transport),
          items: [
            for (final proto in MqttProtocol.values)
              DropdownMenuItem(
                value: proto,
                child: Text(
                  '${_protocolLabels[proto]} (${proto.scheme})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => _setProtocol(v!),
        ),
      ),
      _pad(
        TextFormField(
          controller: _port,
          decoration: InputDecoration(labelText: l10n.port),
          keyboardType: TextInputType.number,
          validator: (v) {
            final n = int.tryParse(v?.trim() ?? '');
            return n == null || n < 1 || n > 65535 ? l10n.to65535 : null;
          },
        ),
      ),
      if (p.protocol.isWebSocket)
        _pad(
          TextFormField(
            controller: _path,
            decoration: InputDecoration(
              labelText: l10n.websocketPath,
              hintText: '/mqtt',
            ),
            autocorrect: false,
          ),
        ),
      _pad(
        TextFormField(
          initialValue: p.name,
          decoration: InputDecoration(
            labelText: l10n.nameOptional,
            hintText: l10n.sameAsTheHost,
          ),
          textCapitalization: TextCapitalization.sentences,
          onSaved: (v) => p.name = v!.trim(),
        ),
      ),
      if (!p.protocol.isSecure)
        ListenableBuilder(
          listenable: Listenable.merge([_host, _pass]),
          builder: (context, _) {
            if (_pass.text.isEmpty ||
                _host.text.trim().isEmpty ||
                BrokerAddress.isLocal(_host.text.trim())) {
              return const SizedBox.shrink();
            }
            return _pad(
              Text(
                l10n.thePasswordTravelsUnencryptedToThis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.colors.warning,
                ),
              ),
            );
          },
        ),
    ];
  }

  Widget _eye() => IconButton(
    tooltip: _showPassword ? l10n.hideLabel : l10n.showLabel,
    icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
    onPressed: () => setState(() => _showPassword = !_showPassword),
  );

  List<Widget> _authFields(BuildContext context) => [
    if (p.authMode == AuthMode.azureSas)
      ..._azureFields()
    else ...[
      _pad(
        TextFormField(
          controller: _user,
          decoration: InputDecoration(labelText: l10n.usernameOptional),
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.username],
        ),
      ),
      _pad(
        TextFormField(
          controller: _pass,
          decoration: InputDecoration(
            labelText: l10n.passwordOptional,
            helperText: l10n.keptInThisDevicesSecureStorage,
            suffixIcon: _eye(),
          ),
          obscureText: !_showPassword,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.password],
        ),
      ),
    ],
    // Of no use, and one more thing to understand, with any other broker.
    ListenableBuilder(
      listenable: _host,
      builder: (context, _) =>
          p.authMode == AuthMode.azureSas ||
              _host.text.toLowerCase().contains('azure')
          ? SwitchListTile(
              title: Text(l10n.azureIotHubToken),
              subtitle: Text(l10n.signInWithADeviceKey),
              value: p.authMode == AuthMode.azureSas,
              onChanged: (v) => _change(
                () => p.authMode = v ? AuthMode.azureSas : AuthMode.password,
              ),
            )
          : const SizedBox.shrink(),
    ),
  ];

  List<Widget> _protocolFields(BuildContext context) {
    final isV5 = p.version == MqttVersion.v5;
    return [
      const TermsLink(),
      _pad(
        DropdownButtonFormField<MqttVersion>(
          style: Theme.of(context).textTheme.bodyLarge,
          initialValue: p.version,
          decoration: InputDecoration(labelText: l10n.mqttVersion),
          items: [
            for (final v in MqttVersion.values)
              DropdownMenuItem(value: v, child: Text(v.label)),
          ],
          onChanged: (v) => _change(() => p.version = v!),
        ),
      ),
      _pad(
        TextFormField(
          key: ValueKey('client-$_clientIdVersion'),
          initialValue: p.clientId,
          decoration: InputDecoration(
            labelText: p.authMode == AuthMode.azureSas
                ? l10n.deviceId
                : l10n.clientId,
            suffixIcon: IconButton(
              tooltip: l10n.generate,
              icon: const Icon(Icons.casino_outlined),
              onPressed: () => _change(() {
                p.clientId = ConnectionProfile.generateClientId();
                _clientIdVersion++;
              }),
            ),
          ),
          autocorrect: false,
          onChanged: (v) => p.clientId = v,
          onSaved: (v) => p.clientId = v!.trim(),
        ),
      ),
      SwitchListTile(
        title: Text(l10n.addARandomEnding),
        subtitle: Text(l10n.aBrokerAllowsEachClientId),
        value: p.appendRandomSuffix,
        onChanged: (v) => _change(() => p.appendRandomSuffix = v),
      ),
      SwitchListTile(
        title: Text(isV5 ? l10n.cleanStart : l10n.cleanSession),
        subtitle: Text(l10n.offTheBrokerKeepsMessagesFor),
        value: p.cleanSession,
        onChanged: (v) => _change(() => p.cleanSession = v),
      ),
      SwitchListTile(
        title: Text(l10n.reconnectAutomatically),
        value: p.autoReconnect,
        onChanged: (v) => _change(() => p.autoReconnect = v),
      ),
      _pad(
        _intField(
          l10n.keepAliveInSeconds,
          p.keepAlive,
          0,
          65535,
          (v) => p.keepAlive = v,
        ),
      ),
      _pad(
        _intField(
          l10n.giveUpConnectingAfterSeconds,
          p.connectTimeout,
          2,
          120,
          (v) => p.connectTimeout = v,
        ),
      ),
      if (isV5)
        _pad(
          _intField(
            l10n.sessionExpiryInSeconds,
            p.sessionExpiry,
            0,
            0xFFFFFFFF,
            (v) => p.sessionExpiry = v,
          ),
        ),
    ];
  }

  int _clientIdVersion = 0;

  List<Widget> _willFields(BuildContext context) => [
    SwitchListTile(
      title: Text(l10n.registerALastWill),
      subtitle: Text(
        p.readOnly
            ? l10n.notUsedWhileTheConnectionIs
            : l10n.theBrokerPublishesThisIfThe,
      ),
      value: p.will.enabled,
      onChanged: (v) => _change(() => p.will.enabled = v),
    ),
    if (p.will.enabled) ...[
      _pad(
        TextFormField(
          initialValue: p.will.topic,
          decoration: InputDecoration(labelText: l10n.willTopic),
          autocorrect: false,
          validator: (v) => p.will.enabled
              ? TopicMatcher.validateTopic(v?.trim() ?? '')
              : null,
          onSaved: (v) => p.will.topic = v!.trim(),
        ),
      ),
      _pad(
        TextFormField(
          initialValue: p.will.payload,
          decoration: InputDecoration(labelText: l10n.willPayload),
          maxLines: 3,
          minLines: 1,
          onSaved: (v) => p.will.payload = v!,
        ),
      ),
      _pad(
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('QoS'),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('0')),
                ButtonSegment(value: 1, label: Text('1')),
                ButtonSegment(value: 2, label: Text('2')),
              ],
              selected: {p.will.qos},
              onSelectionChanged: (s) => _change(() => p.will.qos = s.first),
              showSelectedIcon: false,
            ),
          ],
        ),
      ),
      SwitchListTile(
        title: Text(l10n.retainTheWill),
        value: p.will.retain,
        onChanged: (v) => _change(() => p.will.retain = v),
      ),
    ],
  ];

  List<Widget> _subscriptions(BuildContext context) {
    final isV5 = p.version == MqttVersion.v5;
    return [
      for (final s in p.subscriptions)
        ListTile(
          leading: Checkbox(
            value: s.enabled,
            onChanged: (v) => _change(() => s.enabled = v!),
          ),
          title: Text(s.filter, style: AppTheme.mono(context, size: 14)),
          subtitle: Text('QoS ${s.qos}'),
          onTap: () async {
            final spec = await showSubscriptionEditor(
              context,
              initial: s,
              isV5: isV5,
            );
            if (spec != null) {
              _change(() => p.subscriptions[p.subscriptions.indexOf(s)] = spec);
            }
          },
          trailing: IconButton(
            tooltip: l10n.remove,
            icon: const Icon(Icons.close),
            onPressed: () => _change(() => p.subscriptions.remove(s)),
          ),
        ),
      _pad(
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              final spec = await showSubscriptionEditor(context, isV5: isV5);
              if (spec != null) {
                _change(
                  () => p.subscriptions
                    ..removeWhere((s) => s.filter == spec.filter)
                    ..add(spec),
                );
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.addSubscription),
          ),
        ),
      ),
    ];
  }

  Widget _colorPicker(ThemeData theme) => Wrap(
    spacing: 4,
    children: [
      for (final (i, c) in _colors.indexed)
        Semantics(
          button: true,
          selected: p.color == c,
          label: l10n.colour2(i + 1),
          child: InkResponse(
            onTap: () => _change(() => p.color = c),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: p.color == c
                        ? Border.all(
                            color: theme.colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  String get _tlsSummary => [
    if (p.allowUntrusted) l10n.notChecked else l10n.checked,
    if (_ca.text.isNotEmpty) l10n.ownCa,
    if (_cert.text.isNotEmpty || p.clientP12.isNotEmpty) l10n.clientCertificate,
  ].join(', ');

  @override
  void dispose() {
    for (final c in [_host, _user, _pass, _path, _port]) {
      c.dispose();
    }
    _ca.dispose();
    _cert.dispose();
    _key.dispose();
    super.dispose();
  }

  late final _ca = TextEditingController(text: p.caCertPem);
  late final _cert = TextEditingController(text: p.clientCertPem);
  late final _key = TextEditingController(text: p.clientKeyPem);

  /// Picks a certificate/key file and fills the matching fields.
  Future<void> _loadCertFile({required bool forCa}) async {
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null) return;
    try {
      final c = CertFiles.parse(f.name, await f.readAsBytes());
      _change(() {
        if (c.pkcs12 != null) {
          p.clientP12 = base64Encode(c.pkcs12!);
        }
        if (c.certificatesPem.isNotEmpty) {
          (forCa ? _ca : _cert).text = c.certificatesPem;
        }
        if (c.privateKeyPem.isNotEmpty) _key.text = c.privateKeyPem;
      });
      if (mounted) {
        showSnack(
          context,
          c.pkcs12 != null
              ? l10n.loadedPkcs12Bundle(f.name)
              : l10n.loaded(f.name),
        );
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, l10n.couldNotRead(f.name, e), error: true);
      }
    }
  }

  int _formVersion = 0;
  BrokerPreset? _preset;

  Future<void> _pickPreset() async {
    final preset = await showModalBottomSheet<BrokerPreset>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final x in BrokerPreset.all)
              ListTile(
                leading: Icon(x.icon),
                title: Text(x.name),
                subtitle: Text(x.summary),
                onTap: () => Navigator.pop(ctx, x),
              ),
          ],
        ),
      ),
    );
    if (preset == null || !mounted) return;
    _form.currentState?.save();
    p.host = _host.text.trim();
    p.port = int.tryParse(_port.text) ?? p.port;
    p.wsPath = _path.text;
    _change(() {
      _preset = preset;
      preset.apply(p);
      _host.text = _lastHost = p.host;
      _port.text = '${p.port}';
      _path.text = p.wsPath;
      _formVersion++;
    });
  }

  List<Widget> _presetSection(BuildContext context) {
    final theme = Theme.of(context);
    return [
      ListTile(
        leading: Icon(_preset?.icon ?? Icons.hub_outlined),
        title: Text(_preset?.name ?? l10n.anyMqttBroker),
        subtitle: Text(l10n.pickAServiceToFillIn),
        trailing: const Icon(Icons.arrow_drop_down),
        onTap: _pickPreset,
      ),
      if (_preset != null && _preset!.guide.isNotEmpty)
        _pad(
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _preset!.guide,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _azureFields() => [
    _pad(
      TextFormField(
        initialValue: p.sasKey,
        decoration: InputDecoration(
          labelText: l10n.devicePrimaryKey,
          helperText: l10n.base64KeyFromIotHubDevices,
          suffixIcon: _eye(),
        ),
        obscureText: !_showPassword,
        autocorrect: false,
        enableSuggestions: false,
        validator: (v) {
          final t = v?.trim() ?? '';
          if (t.isEmpty) return l10n.requiredForSasAuthentication;
          try {
            base64Decode(t);
          } on FormatException {
            return l10n.notValidBase64;
          }
          return null;
        },
        onSaved: (v) => p.sasKey = v!.trim(),
      ),
    ),
    _pad(
      _intField(
        l10n.tokenLifetimeMinutes,
        p.sasTtlMinutes,
        1,
        525600,
        (v) => p.sasTtlMinutes = v,
      ),
    ),
    _pad(
      Text(
        l10n.usernameIsGeneratedAsHostDevice,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ),
  ];

  List<Widget> _tlsSection() => [
    SwitchListTile(
      title: Text(l10n.acceptAnyCertificate),
      subtitle: Text(l10n.skipsTheCheckThatThisIs),
      value: p.allowUntrusted,
      onChanged: (v) => _change(() => p.allowUntrusted = v),
    ),
    _pad(
      TextFormField(
        initialValue: p.alpn,
        decoration: InputDecoration(
          labelText: l10n.alpnProtocolsOptional,
          hintText: 'x-amzn-mqtt-ca',
          helperText: l10n.commaSeparatedAwsIotCoreOn,
        ),
        autocorrect: false,
        onSaved: (v) => p.alpn = v!.trim(),
      ),
    ),
    _pem(
      l10n.caCertificate,
      _ca,
      l10n.forBrokersWithAPrivateOr,
      CertCheck.ca,
      () => _loadCertFile(forCa: true),
    ),
    _pem(
      l10n.clientCertificate2,
      _cert,
      l10n.ifTheBrokerAsksClientsFor,
      CertCheck.certificate,
      () => _loadCertFile(forCa: false),
    ),
    _pem(
      l10n.clientPrivateKey,
      _key,
      l10n.keptInThisDevicesSecureStorage,
      (t) => CertCheck.key(
        t,
        certificate: _cert.text,
        password: p.clientKeyPassword,
      ),
      () => _loadCertFile(forCa: false),
    ),
    if (p.clientP12.isNotEmpty)
      _pad(
        Card(
          child: ListTile(
            leading: const Icon(Icons.key_outlined),
            title: Text(l10n.pkcs12ClientCertificate),
            subtitle: Text(
              l10n.kbKeptInSecureStorage(
                (base64Decode(p.clientP12).length / 1024).toStringAsFixed(1),
              ),
            ),
            trailing: IconButton(
              tooltip: l10n.remove,
              icon: const Icon(Icons.close),
              onPressed: () => _change(() => p.clientP12 = ''),
            ),
          ),
        ),
      ),
    if (_key.text.isNotEmpty || p.clientP12.isNotEmpty)
      _pad(
        TextFormField(
          initialValue: p.clientKeyPassword,
          decoration: InputDecoration(
            labelText: p.clientP12.isNotEmpty
                ? l10n.pkcs12KeyPassword
                : l10n.privateKeyPassword,
          ),
          obscureText: true,
          onChanged: (v) => p.clientKeyPassword = v,
          onSaved: (v) => p.clientKeyPassword = v!,
        ),
      ),
  ];

  Widget _pem(
    String label,
    TextEditingController controller,
    String helper,
    String? Function(String) check,
    VoidCallback onLoad,
  ) => _pad(
    TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        hintText: l10n.pastePemOrLoadAFile,
        alignLabelWithHint: true,
        suffixIcon: IconButton(
          tooltip: l10n.loadFromFile,
          icon: const Icon(Icons.upload_file),
          onPressed: onLoad,
        ),
      ),
      style: AppTheme.mono(context, size: 12),
      minLines: 1,
      maxLines: 6,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (_) => setState(() {}),
      validator: (v) => check(v ?? ''),
    ),
  );

  Widget _intField(
    String label,
    int value,
    int min,
    int max,
    void Function(int) set,
  ) => TextFormField(
    initialValue: '$value',
    decoration: InputDecoration(labelText: label),
    keyboardType: TextInputType.number,
    validator: (v) {
      final n = int.tryParse(v ?? '');
      return n == null || n < min || n > max ? l10n.to(min, max) : null;
    },
    onSaved: (v) {
      // Saved without validation by presets; keep the old value if invalid.
      final n = int.tryParse(v!.trim());
      if (n != null) set(n);
    },
  );

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: child,
  );
}
