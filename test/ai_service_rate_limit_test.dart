import 'package:flutter_test/flutter_test.dart';

import 'package:screen_aware_ai/services/ai_service.dart';

void main() {
  test('isRateLimitError detects Gemini 429 / quota error shapes', () {
    expect(
      AiService.isRateLimitError(
        Exception('GenerativeAIException: [429 Too Many Requests] Resource has been exhausted'),
      ),
      isTrue,
    );
    expect(AiService.isRateLimitError('RESOURCE_EXHAUSTED: quota exceeded'), isTrue);
    expect(AiService.isRateLimitError('HTTP 429 rate_limit'), isTrue);
    expect(AiService.isRateLimitError(Exception('network unreachable')), isFalse);
    expect(AiService.isRateLimitError(Exception('API key not valid (400)')), isFalse);
  });

  test('runWithRateLimitRetry retries 429 twice then succeeds', () async {
    var calls = 0;
    final waits = <int>[];
    final result = await AiService.runWithRateLimitRetry(
      () async {
        calls++;
        if (calls <= 2) {
          throw Exception('429 Too Many Requests');
        }
        return 'ok';
      },
      onWait: (attempt, maxRetries, wait) async {
        waits.add(attempt);
      },
      backoff: Duration.zero,
    );

    expect(result, 'ok');
    expect(calls, 3);
    expect(waits, [1, 2]);
  });

  test('runWithRateLimitRetry gives up after maxRetries', () async {
    var calls = 0;
    await expectLater(
      AiService.runWithRateLimitRetry(
        () async {
          calls++;
          throw Exception('429 quota exceeded');
        },
        backoff: Duration.zero,
      ),
      throwsA(isA<Exception>()),
    );
    // 1 initial attempt + 2 retries
    expect(calls, 3);
  });

  test('runWithRateLimitRetry does not retry unrelated errors', () async {
    var calls = 0;
    await expectLater(
      AiService.runWithRateLimitRetry(
        () async {
          calls++;
          throw Exception('socket closed');
        },
        backoff: Duration.zero,
      ),
      throwsA(isA<Exception>()),
    );
    expect(calls, 1);
  });

  test('default backoff is 4 seconds with 2 retries', () {
    expect(AiService.rateLimitBackoff, const Duration(seconds: 4));
    expect(AiService.maxRateLimitRetries, 2);
  });
}
