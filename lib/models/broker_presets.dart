import 'package:flutter/material.dart';

import 'connection_profile.dart';
import '../l10n/l10n.dart';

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

  static List<BrokerPreset> get all => [
    BrokerPreset(
      id: 'generic',
      name: l10n.genericMqtt,
      icon: Icons.hub_outlined,
      summary: l10n.anyBrokerOverTcpTlsOr,
      guide: '',
      apply: (p) {},
    ),
    BrokerPreset(
      id: 'aws',
      name: 'AWS IoT Core',
      icon: Icons.cloud_outlined,
      summary: l10n.mutualTlsWithADeviceCertificate,
      guide: l10n.hostYourAccountEndpointEG,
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
      summary: l10n.deviceIdSasTokenGeneratedFrom,
      guide: l10n.hostYourHubAzureDevicesNet,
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
      summary: l10n.tlsWithUsernamePassword,
      guide: l10n.hostTheClusterUrlFromThe,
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
      summary: l10n.tlsWithUsernamePassword,
      guide: l10n.hostTheDeploymentAddressFromThe,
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
      summary: l10n.mosquittoAddOnOnYourLocal,
      guide: l10n.hostYourHomeAssistantAddressE,
      apply: (p) {
        p
          ..protocol = MqttProtocol.tcp
          ..port = 1883
          ..version = MqttVersion.v311
          ..authMode = AuthMode.password;
        if (p.host.isEmpty) p.host = 'homeassistant.local';
        if (p.name == ConnectionProfile.newName) p.name = 'Home Assistant';
      },
    ),
    BrokerPreset(
      id: 'mosquitto',
      name: l10n.localMosquitto,
      icon: Icons.computer,
      summary: l10n.plainTcpOnYourLan,
      guide: l10n.mosquittoOnlyAllowsAnonymousClientsWhen,
      apply: (p) {
        p
          ..protocol = MqttProtocol.tcp
          ..port = 1883
          ..authMode = AuthMode.password;
      },
    ),
  ];
}
