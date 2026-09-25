import 'package:flutter/material.dart';

import 'connection_profile.dart';

/// A starting point for a new connection to a well known broker/service.
class BrokerPreset {
  const BrokerPreset({
    required this.id,
    required this.name,
    required this.icon,
    required this.summary,
    required this.guide,
    required this.apply,
  });

  final String id;
  final String name;
  final IconData icon;
  final String summary;

  /// Setup notes shown in the editor after picking the preset.
  final String guide;

  /// Sets the preset's defaults on [p] (keeps user-entered host etc. when
  /// the preset has no opinion).
  final void Function(ConnectionProfile p) apply;

  static final all = <BrokerPreset>[
    BrokerPreset(
      id: 'generic',
      name: 'Generic MQTT',
      icon: Icons.hub_outlined,
      summary: 'Any broker over TCP, TLS or WebSockets',
      guide: '',
      apply: (p) {},
    ),
    BrokerPreset(
      id: 'aws',
      name: 'AWS IoT Core',
      icon: Icons.cloud_outlined,
      summary: 'Mutual TLS with a device certificate',
      guide:
          'Host: your account endpoint, e.g. abc123-ats.iot.eu-west-1.amazonaws.com '
          '(AWS IoT console → Settings).\n'
          'Load the device certificate and private key downloaded when you '
          'created the thing. Amazon Root CA 1 is trusted by default.\n'
          'Port 8883 is standard; port 443 works through firewalls using ALPN '
          '"x-amzn-mqtt-ca" (already set).\n'
          'The client ID must be allowed by the thing\'s IoT policy, usually the '
          'thing name. AWS does not accept subscriptions to "#".',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tls
          ..port = 443
          ..alpn = 'x-amzn-mqtt-ca'
          ..version = MqttVersion.v5
          ..authMode = AuthMode.password
          ..appendRandomSuffix = false
          ..subscriptions = [
            SubscriptionSpec(filter: r'$aws/things/+/shadow/#'),
          ];
        if (p.host.isEmpty) p.host = 'xxxxxxxx-ats.iot.us-east-1.amazonaws.com';
      },
    ),
    BrokerPreset(
      id: 'azure',
      name: 'Azure IoT Hub',
      icon: Icons.cloud_queue,
      summary: 'Device ID + SAS token generated from the device key',
      guide:
          'Host: <your-hub>.azure-devices.net. Client ID: the device ID.\n'
          'Paste the device\'s primary key (IoT Hub → Devices → your device). '
          'A fresh SAS token is generated on every connect.\n'
          'Publish device-to-cloud messages to devices/<device-id>/messages/events/. '
          'Cloud-to-device messages, twin responses and direct methods arrive '
          'on the pre-filled subscriptions. IoT Hub does not allow "#".',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tls
          ..port = 8883
          ..version = MqttVersion.v311
          ..authMode = AuthMode.azureSas
          ..appendRandomSuffix = false
          ..alpn = '';
        if (p.host.isEmpty) p.host = 'my-hub.azure-devices.net';
        if (p.clientId.startsWith('mqtteye-')) p.clientId = 'my-device';
        final d = p.clientId;
        p.subscriptions = [
          SubscriptionSpec(filter: 'devices/$d/messages/devicebound/#', qos: 1),
          SubscriptionSpec(filter: r'$iothub/twin/res/#'),
          SubscriptionSpec(filter: r'$iothub/methods/POST/#'),
        ];
      },
    ),
    BrokerPreset(
      id: 'hivemq',
      name: 'HiveMQ Cloud',
      icon: Icons.cloud_circle_outlined,
      summary: 'TLS with username & password',
      guide:
          'Host: the cluster URL from the HiveMQ Cloud console, e.g. '
          'abc123.s1.eu.hivemq.cloud. Create credentials under Access Management.',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tls
          ..port = 8883
          ..version = MqttVersion.v5
          ..authMode = AuthMode.password;
        if (p.host.isEmpty) p.host = 'xxxxxxxx.s1.eu.hivemq.cloud';
      },
    ),
    BrokerPreset(
      id: 'emqx',
      name: 'EMQX Cloud',
      icon: Icons.cloud_sync_outlined,
      summary: 'TLS with username & password',
      guide:
          'Host: the deployment address from the EMQX Cloud console. '
          'Add authentication credentials under Access Control. Serverless '
          'deployments only accept TLS (8883) or secure WebSockets (8084).',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tls
          ..port = 8883
          ..version = MqttVersion.v5
          ..authMode = AuthMode.password;
      },
    ),
    BrokerPreset(
      id: 'homeassistant',
      name: 'Home Assistant',
      icon: Icons.home_outlined,
      summary: 'Mosquitto add-on on your local network',
      guide:
          'Host: your Home Assistant address, e.g. homeassistant.local or its IP. '
          'Use a Home Assistant user (or the add-on\'s logins) as username and password.',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tcp
          ..port = 1883
          ..version = MqttVersion.v311
          ..authMode = AuthMode.password;
        if (p.host.isEmpty) p.host = 'homeassistant.local';
        if (p.name == 'New connection') p.name = 'Home Assistant';
      },
    ),
    BrokerPreset(
      id: 'mosquitto',
      name: 'Local Mosquitto',
      icon: Icons.computer,
      summary: 'Plain TCP on your LAN',
      guide:
          'Mosquitto 2 only allows anonymous clients when configured with '
          '"allow_anonymous true"; otherwise set a username and password.',
      apply: (p) {
        p
          ..protocol = MqttProtocol.tcp
          ..port = 1883
          ..authMode = AuthMode.password;
      },
    ),
  ];
}
