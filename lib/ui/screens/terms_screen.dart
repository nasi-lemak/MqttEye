import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../widgets/common.dart';

/// The words of MQTT that the app uses, each explained in a few lines.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static void open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const TermsScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.terms)),
      body: CenteredList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          for (final (term, text) in [
            (l.broker, l.termBroker),
            (l.topic, l.termTopic),
            (l.termSubscriptionTitle, l.termSubscription),
            (l.payload, l.termPayload),
            ('QoS', l.termQos),
            (l.termRetainedTitle, l.termRetained),
            (l.clientId, l.termClientId),
            (l.termSessionTitle, l.termSession),
            ('Keep alive', l.termKeepAlive),
            (l.lastWill, l.termWill),
            (r'\$SYS', l.termSys),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(term, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(text, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opens [TermsScreen] from where its words are used.
class TermsLink extends StatelessWidget {
  const TermsLink({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      onPressed: () => TermsScreen.open(context),
      child: Text(context.l10n.termsLink),
    ),
  );
}
