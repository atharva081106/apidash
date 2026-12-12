import 'package:apidash/models/settings_model.dart';
import 'package:apidash/providers/settings_providers.dart';
import 'package:apidash/services/agentic_services/agent_caller.dart';
import 'package:apidash/services/agentic_services/agents/semantic_analyser.dart';
import 'package:apidash_core/apidash_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('APIDashAgentCaller', () {
    testWidgets('throws NO_DEFAULT_LLM when defaultAIModel is null', (
      tester,
    ) async {
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(
              (ref) => ThemeStateNotifier(
                settingsModel: const SettingsModel(defaultAIModel: null),
              ),
            ),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                capturedRef = ref;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      final caller = APIDashAgentCaller();
      expect(
        () => caller.call(
          ResponseSemanticAnalyser(),
          ref: capturedRef,
          input: AgentInputs(query: 'test'),
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('NO_DEFAULT_LLM'),
          ),
        ),
      );
    });
  });
}
