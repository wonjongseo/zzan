import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/core/support_email.dart';

void main() {
  test('mailto preserves recipient, spaces, Unicode and reserved characters', () {
    const subject = '[ZZAN] 오류 & 日本語';
    const body = 'A+B? #1\n내용';
    final link = supportMailto(subject, body);
    final uri = Uri.parse(link);
    expect(uri.scheme, 'mailto');
    expect(uri.path, supportEmail);
    expect(uri.queryParameters['subject'], subject);
    expect(uri.queryParameters['body'], body);
    expect(link, contains('%20'));
    expect(link, contains('%2B'));
  });
}
