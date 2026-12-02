/// Stable bridge error categories. These values are our ABI, not EOS enums.
enum EosLimit {
  rate('eos_rate_limited', 2),
  usage('eos_usage_limited', 3),
  packet('eos_packet_limited', 4);

  const EosLimit(this.code, this.nativeStatus);
  final String code;
  final int nativeStatus;

  static EosLimit? fromCode(String code) {
    for (final limit in values) {
      if (limit.code == code) return limit;
    }
    return null;
  }

  static EosLimit? fromNativeStatus(int status) {
    for (final limit in values) {
      if (limit.nativeStatus == status) return limit;
    }
    return null;
  }
}

class EosLimitException implements Exception {
  const EosLimitException(this.limit);
  final EosLimit limit;
  @override
  String toString() => limit.code;
}

/// Local protection against repeated requests. This is NOT an EOS reset time,
/// a per-user daily allowance, or a guarantee that retrying will succeed.
/// Shared by all EOS rooms in this app process. LAN/Nearby never consult it.
class EosRetryGate {
  EosRetryGate({DateTime Function()? now}) : _now = now ?? DateTime.now;
  static const cooldown = Duration(seconds: 60);
  final DateTime Function() _now;
  DateTime? _until;
  EosLimit? _limit;

  EosLimit? get active {
    final until = _until;
    return until != null && _now().isBefore(until) ? _limit : null;
  }

  void record(EosLimit limit) {
    // Duplicate events for the same failed connection must not extend the wait.
    if (active != null) return;
    _limit = limit;
    _until = _now().add(cooldown);
  }

  void check() {
    final limit = active;
    if (limit != null) throw EosLimitException(limit);
  }
}
