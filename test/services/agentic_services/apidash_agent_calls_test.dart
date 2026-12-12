import 'package:apidash/services/agentic_services/agent_caller.dart';
import 'package:apidash/services/agentic_services/agents/agents.dart';
import 'package:apidash/services/agentic_services/apidash_agent_calls.dart';
import 'package:apidash_core/apidash_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAgentCaller extends Mock implements APIDashAgentCaller {}

class _FakeAIAgent extends Fake implements AIAgent {}

class _FakeAgentInputs extends Fake implements AgentInputs {}

Future<WidgetRef> _pumpWidgetRef(WidgetTester tester) async {
  late WidgetRef capturedRef;
  await tester.pumpWidget(
    ProviderScope(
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
  return capturedRef;
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeAIAgent());
    registerFallbackValue(_FakeAgentInputs());
  });

  group('apidash_agent_calls', () {
    late _MockAgentCaller mockCaller;
    late APIDashAgentCaller originalInstance;

    setUp(() {
      originalInstance = APIDashAgentCaller.instance;
      mockCaller = _MockAgentCaller();
      APIDashAgentCaller.instance = mockCaller;
    });

    tearDown(() {
      APIDashAgentCaller.instance = originalInstance;
    });

    group('generateSDUICodeFromResponse', () {
      testWidgets('returns STAC code when all agents succeed', (tester) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<ResponseSemanticAnalyser>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'SEMANTIC_ANALYSIS': 'analysis_out'});

        when(
          () => mockCaller.call(
            any(that: isA<IntermediateRepresentationGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'INTERMEDIATE_REPRESENTATION': 'ir_out'});

        when(
          () => mockCaller.call(
            any(that: isA<StacGenBot>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'STAC': '{"type":"text"}'});

        final result = await generateSDUICodeFromResponse(
          ref: ref,
          apiResponse: '{"ok":true}',
        );

        expect(result, '{"type":"text"}');
      });

      testWidgets('returns null when semantic analysis or IR is null', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<ResponseSemanticAnalyser>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => null);

        when(
          () => mockCaller.call(
            any(that: isA<IntermediateRepresentationGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'INTERMEDIATE_REPRESENTATION': 'ir_out'});

        final result = await generateSDUICodeFromResponse(
          ref: ref,
          apiResponse: '{"ok":true}',
        );

        expect(result, isNull);
        verifyNever(
          () => mockCaller.call(
            any(that: isA<StacGenBot>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        );
      });

      testWidgets('returns null when StacGenBot returns null', (tester) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<ResponseSemanticAnalyser>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'SEMANTIC_ANALYSIS': 'analysis_out'});

        when(
          () => mockCaller.call(
            any(that: isA<IntermediateRepresentationGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'INTERMEDIATE_REPRESENTATION': 'ir_out'});

        when(
          () => mockCaller.call(
            any(that: isA<StacGenBot>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => null);

        final result = await generateSDUICodeFromResponse(
          ref: ref,
          apiResponse: '{"ok":true}',
        );

        expect(result, isNull);
      });
    });

    group('modifySDUICodeUsingPrompt', () {
      testWidgets('returns modified STAC code when StacModifierBot succeeds', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<StacModifierBot>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'STAC': '{"type":"column"}'});

        final result = await modifySDUICodeUsingPrompt(
          ref: ref,
          generatedSDUI: '{"type":"text"}',
          modificationRequest: 'Wrap in column',
        );

        expect(result, '{"type":"column"}');
      });

      testWidgets('returns null when StacModifierBot returns null', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<StacModifierBot>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => null);

        final result = await modifySDUICodeUsingPrompt(
          ref: ref,
          generatedSDUI: '{"type":"text"}',
          modificationRequest: 'Wrap in column',
        );

        expect(result, isNull);
      });
    });

    group('generateAPIToolUsingRequestData', () {
      testWidgets('returns tool definition when both agents succeed', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<APIToolFunctionGenerator>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'FUNC': 'def fetch_user(): pass'});

        when(
          () => mockCaller.call(
            any(that: isA<ApiToolBodyGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'TOOL': 'tool_definition_code'});

        final result = await generateAPIToolUsingRequestData(
          ref: ref,
          requestData: '{"url":"https://example.com"}',
          targetLanguage: 'Python',
          selectedAgent: 'LangChain',
        );

        expect(result, 'tool_definition_code');
      });

      testWidgets('returns null when APIToolFunctionGenerator returns null', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<APIToolFunctionGenerator>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => null);

        final result = await generateAPIToolUsingRequestData(
          ref: ref,
          requestData: '{"url":"https://example.com"}',
          targetLanguage: 'Python',
          selectedAgent: 'LangChain',
        );

        expect(result, isNull);
        verifyNever(
          () => mockCaller.call(
            any(that: isA<ApiToolBodyGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        );
      });

      testWidgets('returns null when ApiToolBodyGen returns null', (
        tester,
      ) async {
        final ref = await _pumpWidgetRef(tester);

        when(
          () => mockCaller.call(
            any(that: isA<APIToolFunctionGenerator>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => {'FUNC': 'def fetch_user(): pass'});

        when(
          () => mockCaller.call(
            any(that: isA<ApiToolBodyGen>()),
            ref: ref,
            input: any(named: 'input'),
          ),
        ).thenAnswer((_) async => null);

        final result = await generateAPIToolUsingRequestData(
          ref: ref,
          requestData: '{"url":"https://example.com"}',
          targetLanguage: 'Python',
          selectedAgent: 'LangChain',
        );

        expect(result, isNull);
      });
    });
  });
}
