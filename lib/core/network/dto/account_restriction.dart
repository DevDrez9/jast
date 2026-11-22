class AccountRestriction {
  const AccountRestriction({required this.reason, this.suspendedUntil, this.banned = false});

  final String reason;
  final DateTime? suspendedUntil;
  final bool banned;

  static AccountRestriction? fromResponse(int? status, Object? body) {
    if ((status != 403 && status != 401) || body is! Map) return null;
    final message = body['message'];
    final date = body['suspendedUntil'];
    final until = date is String ? DateTime.tryParse(date) : null;
    final reason = body['reason'];
    if (status == 403 && until != null) {
      return AccountRestriction(
        reason: reason is String && reason.isNotEmpty
            ? reason
            : message is String
            ? message
            : 'Cuenta suspendida',
        suspendedUntil: until,
      );
    }
    final lower = message is String ? message.toLowerCase() : '';
    if (body['banned'] == true ||
        body['status'] == 'BANNED' ||
        body['code'] == 'ACCOUNT_BANNED' ||
        lower.contains('cuenta baneada') ||
        lower.contains('usuario baneado') ||
        lower.contains('cuenta bloqueada permanentemente')) {
      return AccountRestriction(
        reason: reason is String && reason.isNotEmpty
            ? reason
            : message is String
            ? message
            : 'Cuenta bloqueada permanentemente',
        banned: true,
      );
    }
    return null;
  }
}
