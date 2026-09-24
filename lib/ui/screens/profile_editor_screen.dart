import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../services/profile_store.dart';
import '../widgets/common.dart';
import 'subscriptions_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _isNew = widget.profile == null;
    p = widget.profile?.copy() ?? ConnectionProfile();
  }

  void _setProtocol(MqttProtocol proto) {
    setState(() {
      // Follow the protocol's default port unless the user customized it.
      if (MqttProtocol.values.any((x) => x.defaultPort == p.port) ||
          p.port == 8080 ||
          p.port == 8081) {
        p.port = proto.defaultPort;
      }
      p.protocol = proto;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    if (p.name.trim().isEmpty) p.name = p.host;
    await context.read<ProfileStore>().save(p);
    if (mounted) Navigator.pop(context, p);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isV5 = p.version == MqttVersion.v5;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New connection' : 'Edit connection'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            const SectionHeader('General'),
            _pad(
              TextFormField(
                initialValue: p.name,
                decoration: const InputDecoration(labelText: 'Name'),
                textCapitalization: TextCapitalization.sentences,
                onSaved: (v) => p.name = v!.trim(),
              ),
            ),
            _pad(
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final c in _colors)
                      GestureDetector(
                        onTap: () => setState(() => p.color = c),
                        child: Container(
                          width: 32,
                          height: 32,
                          margin: const EdgeInsets.only(right: 10),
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
                  ],
                ),
              ),
            ),
            const SectionHeader('Broker'),
            _pad(
              SegmentedButton<MqttProtocol>(
                segments: [
                  for (final proto in MqttProtocol.values)
                    ButtonSegment(
                      value: proto,
                      label: Text(proto.scheme.replaceAll('://', '')),
                    ),
                ],
                selected: {p.protocol},
                onSelectionChanged: (s) => _setProtocol(s.first),
                showSelectedIcon: false,
              ),
            ),
            _pad(
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      initialValue: p.host,
                      decoration: const InputDecoration(
                        labelText: 'Host',
                        hintText: 'broker.example.com',
                      ),
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Required'
                          : v.contains('://')
                          ? 'Enter host only, pick protocol above'
                          : null,
                      onSaved: (v) => p.host = v!.trim(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('port-${p.protocol}'),
                      initialValue: '${p.port}',
                      decoration: const InputDecoration(labelText: 'Port'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return n == null || n < 1 || n > 65535
                            ? 'Invalid'
                            : null;
                      },
                      onChanged: (v) => p.port = int.tryParse(v) ?? p.port,
                      onSaved: (v) => p.port = int.parse(v!),
                    ),
                  ),
                ],
              ),
            ),
            if (p.protocol.isWebSocket)
              _pad(
                TextFormField(
                  initialValue: p.wsPath,
                  decoration: const InputDecoration(
                    labelText: 'WebSocket path',
                    hintText: '/mqtt',
                  ),
                  autocorrect: false,
                  onSaved: (v) => p.wsPath = v!.trim(),
                ),
              ),
            _pad(
              Row(
                children: [
                  Text('MQTT version', style: theme.textTheme.bodyLarge),
                  const Spacer(),
                  SegmentedButton<MqttVersion>(
                    segments: [
                      for (final v in MqttVersion.values)
                        ButtonSegment(value: v, label: Text(v.label)),
                    ],
                    selected: {p.version},
                    onSelectionChanged: (s) =>
                        setState(() => p.version = s.first),
                    showSelectedIcon: false,
                  ),
                ],
              ),
            ),
            const SectionHeader('Authentication'),
            _pad(
              TextFormField(
                initialValue: p.username,
                decoration: const InputDecoration(labelText: 'Username'),
                autocorrect: false,
                onSaved: (v) => p.username = v!,
              ),
            ),
            _pad(
              TextFormField(
                initialValue: p.password,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: 'Stored in the device keychain',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                onSaved: (v) => p.password = v!,
              ),
            ),
            _pad(
              TextFormField(
                key: ValueKey(p.clientId),
                initialValue: p.clientId,
                decoration: InputDecoration(
                  labelText: 'Client ID',
                  suffixIcon: IconButton(
                    tooltip: 'Generate',
                    icon: const Icon(Icons.casino_outlined),
                    onPressed: () => setState(
                      () => p.clientId = ConnectionProfile.generateClientId(),
                    ),
                  ),
                ),
                autocorrect: false,
                onChanged: (v) => p.clientId = v,
                onSaved: (v) => p.clientId = v!.trim(),
              ),
            ),
            SwitchListTile(
              title: const Text('Append random suffix'),
              subtitle: const Text(
                'Avoids clashes when the same profile runs on several devices',
              ),
              value: p.appendRandomSuffix,
              onChanged: (v) => setState(() => p.appendRandomSuffix = v),
            ),
            const SectionHeader('Session'),
            SwitchListTile(
              title: Text(isV5 ? 'Clean start' : 'Clean session'),
              value: p.cleanSession,
              onChanged: (v) => setState(() => p.cleanSession = v),
            ),
            SwitchListTile(
              title: const Text('Auto reconnect'),
              subtitle: const Text(
                'Reconnect with back-off when the link drops',
              ),
              value: p.autoReconnect,
              onChanged: (v) => setState(() => p.autoReconnect = v),
            ),
            _pad(
              Row(
                children: [
                  Expanded(
                    child: _intField(
                      'Keep alive (s)',
                      p.keepAlive,
                      0,
                      65535,
                      (v) => p.keepAlive = v,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _intField(
                      'Timeout (s)',
                      p.connectTimeout,
                      2,
                      120,
                      (v) => p.connectTimeout = v,
                    ),
                  ),
                  if (isV5) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: _intField(
                        'Session expiry (s)',
                        p.sessionExpiry,
                        0,
                        0xFFFFFFFF,
                        (v) => p.sessionExpiry = v,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (p.protocol.isSecure) ..._tlsSection(),
            const SectionHeader('Last will'),
            SwitchListTile(
              title: const Text('Send last will'),
              subtitle: const Text(
                'Broker publishes this if the client disconnects unexpectedly',
              ),
              value: p.will.enabled,
              onChanged: (v) => setState(() => p.will.enabled = v),
            ),
            if (p.will.enabled) ...[
              _pad(
                TextFormField(
                  initialValue: p.will.topic,
                  decoration: const InputDecoration(labelText: 'Will topic'),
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
                  decoration: const InputDecoration(labelText: 'Will payload'),
                  maxLines: 3,
                  minLines: 1,
                  onSaved: (v) => p.will.payload = v!,
                ),
              ),
              _pad(
                Row(
                  children: [
                    const Text('QoS'),
                    const SizedBox(width: 12),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('0')),
                        ButtonSegment(value: 1, label: Text('1')),
                        ButtonSegment(value: 2, label: Text('2')),
                      ],
                      selected: {p.will.qos},
                      onSelectionChanged: (s) =>
                          setState(() => p.will.qos = s.first),
                      showSelectedIcon: false,
                    ),
                    const Spacer(),
                    const Text('Retain'),
                    Switch(
                      value: p.will.retain,
                      onChanged: (v) => setState(() => p.will.retain = v),
                    ),
                  ],
                ),
              ),
            ],
            SectionHeader(
              'Subscriptions',
              trailing: TextButton.icon(
                onPressed: () async {
                  final spec = await showSubscriptionEditor(
                    context,
                    isV5: isV5,
                  );
                  if (spec != null) {
                    setState(() {
                      p.subscriptions
                        ..removeWhere((s) => s.filter == spec.filter)
                        ..add(spec);
                    });
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            if (p.subscriptions.isEmpty)
              _pad(
                Text(
                  'No subscriptions: nothing will be received.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            for (final s in p.subscriptions)
              ListTile(
                dense: true,
                leading: Checkbox(
                  value: s.enabled,
                  onChanged: (v) => setState(() => s.enabled = v!),
                ),
                title: Text(
                  s.filter,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                subtitle: Text('QoS ${s.qos}'),
                onTap: () async {
                  final spec = await showSubscriptionEditor(
                    context,
                    initial: s,
                    isV5: isV5,
                  );
                  if (spec != null) {
                    setState(() {
                      final i = p.subscriptions.indexOf(s);
                      p.subscriptions[i] = spec;
                    });
                  }
                },
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => p.subscriptions.remove(s)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tlsSection() => [
    const SectionHeader('TLS'),
    SwitchListTile(
      title: const Text('Allow untrusted certificates'),
      subtitle: const Text(
        'Accept self-signed or mismatched certificates (insecure)',
      ),
      value: p.allowUntrusted,
      onChanged: (v) => setState(() => p.allowUntrusted = v),
    ),
    _pem(
      'CA certificate (PEM)',
      p.caCertPem,
      (v) => p.caCertPem = v,
      'Trust a private CA in addition to system roots',
    ),
    _pem(
      'Client certificate (PEM)',
      p.clientCertPem,
      (v) => p.clientCertPem = v,
      'For mutual TLS',
    ),
    _pem(
      'Client private key (PEM)',
      p.clientKeyPem,
      (v) => p.clientKeyPem = v,
      'Stored in the device keychain',
    ),
    if (p.clientKeyPem.isNotEmpty)
      _pad(
        TextFormField(
          initialValue: p.clientKeyPassword,
          decoration: const InputDecoration(labelText: 'Private key password'),
          obscureText: true,
          onSaved: (v) => p.clientKeyPassword = v!,
        ),
      ),
  ];

  Widget _pem(
    String label,
    String value,
    void Function(String) onSaved,
    String helper,
  ) => _pad(
    TextFormField(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        hintText: '-----BEGIN CERTIFICATE-----',
        alignLabelWithHint: true,
      ),
      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
      minLines: 1,
      maxLines: 6,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (v) {
        // Rebuild so the key password field appears when a key is pasted.
        if (label.contains('key') && v.isNotEmpty != value.isNotEmpty) {
          setState(() => onSaved(v));
        }
      },
      validator: (v) {
        final t = v?.trim() ?? '';
        if (t.isNotEmpty && !t.startsWith('-----BEGIN')) {
          return 'Expected PEM data starting with -----BEGIN';
        }
        return null;
      },
      onSaved: (v) => onSaved(v!.trim()),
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
      return n == null || n < min || n > max ? '$min–$max' : null;
    },
    onSaved: (v) => set(int.parse(v!)),
  );

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: child,
  );
}
