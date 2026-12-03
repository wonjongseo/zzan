const supportEmail = 'visionwill3322@gmail.com';

/// Use RFC 6068 percent encoding, not form encoding (+ for spaces).
String supportMailto(String subject, String body) =>
    'mailto:$supportEmail?subject=${Uri.encodeComponent(subject)}'
    '&body=${Uri.encodeComponent(body)}';
