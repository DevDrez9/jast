part of 'mock_v4.dart';

// Identidad (rostro + carnet) y solicitudes de repartidor (v4).
// `/identity/verifications*`, `/delivery/application*`,
// `/admin/identity/verifications*` y `/admin/delivery/applications*`.

extension MockV4Identity on MockV4 {
  List<Json> get _identities => _store.identities;

  static const _gestures = [
    'Muestra 3 dedos con la mano derecha',
    'Toca tu oreja izquierda',
    'Levanta el pulgar junto a tu cara',
    'Gira un poco la cabeza a la derecha',
  ];

  Json _identityUser(String userId) {
    final u = AccountFixtures.userById(userId);
    final auth = _auth;
    return {
      'id': userId,
      'email': u?['email'] ?? auth?.email ?? '',
      'displayName': u?['displayName'] ?? auth?.name,
      'phone': u?['phone'] ?? auth?.phone ?? '',
    };
  }

  /// `IdentityVerificationDto` (sin el CI ni el OCR, que solo ve el admin).
  Json _publicIdentity(Json v) => {
        for (final e in v.entries)
          if (e.key != 'ciNumber' && e.key != 'ocrData') e.key: e.value,
        'hasCiFront': v['ciFrontUrl'] != null,
        'hasCiBack': v['ciBackUrl'] != null,
        'hasSelfie': v['selfieUrl'] != null,
      };

  Json? _identity(String id) {
    for (final v in _identities) {
      if (v['id'] == id) return v;
    }
    return null;
  }

  /// La última verificación de cada propósito del usuario.
  List<Json> _latestOf(String userId) {
    final byPurpose = <String, Json>{};
    for (final v in _identities.where((v) => v['userId'] == userId)) {
      final prev = byPurpose[v['purpose']];
      if (prev == null || asString(v['createdAt']).compareTo(asString(prev['createdAt'])) > 0) byPurpose[asString(v['purpose'])] = v;
    }
    // Una tienda nueva del mock (KYC sin aprobar) no hereda la verificación vieja.
    if (_auth != null && _auth!.kycStatus != KycStatus.approved && byPurpose['SELLER']?['isLegacy'] == true) byPurpose.remove('SELLER');
    return byPurpose.values.toList();
  }

  /// `GET /identity/verifications/me`.
  List<Json> myVerifications() => [for (final v in _latestOf(_userId)) _publicIdentity(v)];

  /// `POST /identity/verifications { purpose, ciNumber, consent }` → reto
  /// de prueba de vida (gesto y código que deben verse en la selfie).
  Json startVerification({required IdentityPurpose purpose, required String ciNumber, required bool consent}) {
    if (!consent) _bad('Debes aceptar el tratamiento de tus datos para verificar tu identidad');
    final ci = ciNumber.trim();
    if (!RegExp(r'^\d{5,10}([- ]?[0-9A-Za-z]{1,3})?$').hasMatch(ci)) _bad('Número de carnet inválido');
    final userId = _userId;
    final latest = _latestOf(userId);
    if (latest.any((v) => v['status'] == 'APPROVED') && (purpose == IdentityPurpose.rider || latest.any((v) => v['purpose'] == purpose.api && v['status'] == 'APPROVED'))) {
      _bad('Tu identidad ya está verificada: no necesitas repetirla');
    }
    final same = latest.where((v) => v['purpose'] == purpose.api).firstOrNull;
    if (same != null && same['status'] == 'PENDING') {
      return {..._publicIdentity(same), 'message': 'Continúa con tu verificación: faltan fotos'};
    }
    if (same != null && (same['status'] == 'PROCESSING' || same['status'] == 'MANUAL_REVIEW')) {
      _conflict('Tu verificación está en revisión. Te avisaremos cuando terminemos.');
    }
    final code = (1000 + _random.nextInt(9000)).toString();
    final v = <String, dynamic>{
      'id': _newId('idv'),
      'userId': userId,
      'purpose': purpose.api,
      'provider': 'MANUAL',
      'providerRef': null,
      'status': 'PENDING',
      'ciFrontUrl': null,
      'ciBackUrl': null,
      'selfieUrl': null,
      'livenessChallenge': '${_gestures[_random.nextInt(_gestures.length)]} y sostén un papel con el código $code',
      'ocrMatched': null,
      'faceMatchScore': null,
      'livenessScore': null,
      'attempts': (same == null ? 0 : asInt(same['attempts'])) + 1,
      'rejectionReason': null,
      'reviewedById': null,
      'reviewedAt': null,
      'consentAt': _now(),
      'consentVersion': '2026-10',
      'mediaPurgedAt': null,
      'isLegacy': false,
      'createdAt': _now(),
      'updatedAt': _now(),
      'ciNumber': ci,
      'ocrData': null,
    };
    _identities.add(v);
    return {..._publicIdentity(v), 'message': 'Toma las 3 fotos: anverso y reverso del carnet y una selfie haciendo el gesto.'};
  }

  /// `POST /identity/verifications/didit-session`.
  Json startDiditSession({required IdentityPurpose purpose, String? ciNumber, required bool consent}) {
    if (purpose != IdentityPurpose.seller) _bad('Didit solo está disponible para vendedores');
    if (!consent) _bad('Debes aceptar el tratamiento de tus datos para verificar tu identidad');
    final userId = _userId;
    final same = _latestOf(userId).where((v) => v['purpose'] == purpose.api).firstOrNull;
    if (same != null && same['status'] == 'APPROVED') {
      return {..._publicIdentity(same), 'sessionUrl': null, 'message': 'Tu identidad ya está verificada'};
    }
    const sessionUrl = 'https://verify.didit.me/demo';
    if (same != null && same['provider'] == 'DIDIT' && same['status'] == 'PENDING') {
      return {..._publicIdentity(same), 'sessionUrl': sessionUrl, 'message': 'Continúa con tu verificación en Didit'};
    }
    if (same != null && (same['status'] == 'PROCESSING' || same['status'] == 'MANUAL_REVIEW')) {
      _conflict('Tu verificación está en revisión. Te avisaremos cuando terminemos.');
    }
    final now = _now();
    final v = _seedIdentity(_newId('idv'), userId, purpose.api, 'PENDING', ci: ciNumber, photos: false)
      ..addAll({
        'provider': 'DIDIT',
        'livenessChallenge': null,
        'attempts': (same == null ? 0 : asInt(same['attempts'])) + 1,
        'consentAt': now,
        'createdAt': now,
        'updatedAt': now,
      });
    _identities.add(v);
    return {..._publicIdentity(v), 'sessionUrl': sessionUrl, 'message': 'Verifica tu identidad en Didit'};
  }

  /// `POST /identity/verifications/:id/didit-sync`.
  Json syncDidit(String id) {
    final v = _identity(id) ?? _notFound('Verificación no encontrada');
    if (v['userId'] != _userId) _forbidden('Esta verificación no es tuya');
    if (v['provider'] != 'DIDIT') _bad('Esta verificación no usa Didit');
    v['status'] = 'APPROVED';
    v['updatedAt'] = _now();
    _ref.read(authProvider.notifier).updateKycStatus(KycStatus.approved);
    return _publicIdentity(v);
  }

  /// `PUT /identity/verifications/:id/documents/:kind` (multipart `file`).
  Json uploadIdentityDocument(String id, IdentityDocumentKind kind) {
    final v = _identity(id) ?? _notFound('Verificación no encontrada');
    if (v['userId'] != _userId) _forbidden('Esta verificación no es tuya');
    if (v['status'] != 'PENDING') _bad('Esta verificación ya se envió');
    final url = 'private://identity/$id/${kind.api.toLowerCase()}.jpg';
    switch (kind) {
      case IdentityDocumentKind.ciFront:
        v['ciFrontUrl'] = url;
        v['ocrData'] = {'text': 'ESTADO PLURINACIONAL DE BOLIVIA · CÉDULA DE IDENTIDAD', 'ciNumber': v['ciNumber']};
        v['ocrMatched'] = true;
      case IdentityDocumentKind.ciBack:
        v['ciBackUrl'] = url;
      case IdentityDocumentKind.selfie:
        v['selfieUrl'] = url;
    }
    v['updatedAt'] = _now();
    return _publicIdentity(v);
  }

  /// `POST /identity/verifications/:id/submit` → PROCESSING → MANUAL_REVIEW
  /// (por ahora decide el admin).
  Json submitVerification(String id) {
    final v = _identity(id) ?? _notFound('Verificación no encontrada');
    if (v['userId'] != _userId) _forbidden('Esta verificación no es tuya');
    final missing = [
      if (v['ciFrontUrl'] == null) 'anverso del carnet',
      if (v['ciBackUrl'] == null) 'reverso del carnet',
      if (v['selfieUrl'] == null) 'selfie',
    ];
    if (missing.isNotEmpty) _bad('Faltan fotos: ${missing.join(', ')}');
    v['status'] = 'MANUAL_REVIEW';
    v['faceMatchScore'] = 0.86 + _random.nextDouble() * 0.1;
    v['livenessScore'] = 0.8 + _random.nextDouble() * 0.15;
    v['updatedAt'] = _now();
    if (v['purpose'] == 'SELLER') _ref.read(authProvider.notifier).updateKycStatus(KycStatus.manualReview);
    return {..._publicIdentity(v), 'message': 'Recibimos tus fotos. Estamos revisando tu identidad: te avisaremos.'};
  }

  // ── Admin: identidad ───────────────────────────────────────────────

  /// `GET /admin/identity/verifications?status=&purpose=`.
  Json adminVerifications({IdentityStatus? status, IdentityPurpose? purpose, int page = 1, int limit = 30}) {
    final list = [
      for (final v in _identities)
        if ((status == null || v['status'] == status.api) && (purpose == null || v['purpose'] == purpose.api) && v['isLegacy'] != true) v,
    ]..sort((a, b) => asString(b['updatedAt']).compareTo(asString(a['updatedAt'])));
    final start = ((page - 1) * limit).clamp(0, list.length);
    final end = (start + limit).clamp(0, list.length);
    return {
      'data': [for (final v in list.sublist(start, end)) {..._publicIdentity(v), 'user': _identityUser(asString(v['userId']))}],
      'total': list.length,
      'page': page,
      'limit': limit,
    };
  }

  /// `GET /admin/identity/verifications/:id`: fotos, CI declarado, OCR, reto
  /// y el mismo CI en otras cuentas.
  Json adminVerification(String id) {
    final v = _identity(id) ?? _notFound('Verificación no encontrada');
    return {
      ..._publicIdentity(v),
      'ciNumber': v['ciNumber'],
      'ocrData': v['ocrData'],
      'user': _identityUser(asString(v['userId'])),
      'sameCiInOtherAccounts': [
        for (final o in _identities)
          if (o['id'] != id && o['userId'] != v['userId'] && o['ciNumber'] != null && o['ciNumber'] == v['ciNumber'])
            {'id': o['id'], 'userId': o['userId'], 'status': o['status'], 'purpose': o['purpose']},
      ],
    };
  }

  /// `POST /admin/identity/verifications/:id/decision { decision, reason? }`.
  Json decideVerification(String id, {required IdentityStatus decision, String? reason}) {
    final v = _identity(id) ?? _notFound('Verificación no encontrada');
    if (decision != IdentityStatus.approved && decision != IdentityStatus.rejected) _bad('La decisión debe ser APPROVED o REJECTED');
    if (decision == IdentityStatus.rejected && (reason == null || reason.trim().length < 5)) _bad('Indica el motivo del rechazo');
    v['status'] = decision.api;
    v['rejectionReason'] = decision == IdentityStatus.rejected ? reason!.trim() : null;
    v['reviewedById'] = 'user_admin';
    v['reviewedAt'] = _now();
    v['updatedAt'] = _now();
    final mine = v['userId'] == MockSeeds.currentUserId;
    if (v['purpose'] == 'SELLER' && mine) {
      _ref.read(authProvider.notifier).updateKycStatus(decision == IdentityStatus.approved ? KycStatus.approved : KycStatus.rejected);
    }
    if (mine) {
      _notify(
        decision == IdentityStatus.approved ? 'Identidad verificada' : 'No pudimos verificar tu identidad',
        decision == IdentityStatus.approved ? '${v['purpose'] == 'SELLER' ? 'Ya puedes publicar y vender' : 'Tu identidad de repartidor quedó verificada'}.' : 'Motivo: ${reason!.trim()}. Puedes intentarlo de nuevo.',
        type: NotificationType.security,
        category: 'Cuenta',
        link: v['purpose'] == 'SELLER' ? '/identity?purpose=SELLER' : '/identity?purpose=RIDER',
      );
    }
    return adminVerification(id);
  }

  // ── Semilla ────────────────────────────────────────────────────────

  Json _seedIdentity(String id, String userId, String purpose, String status,
      {String? ci, bool legacy = false, bool photos = true, int daysAgo = 2, String? reason}) {
    final created = ago(days: daysAgo);
    return {
      'id': id,
      'userId': userId,
      'purpose': purpose,
      'provider': legacy ? 'LEGACY_KYC' : 'MANUAL',
      'providerRef': null,
      'status': status,
      'ciFrontUrl': photos ? 'https://picsum.photos/seed/$id-front/600/380' : null,
      'ciBackUrl': photos ? 'https://picsum.photos/seed/$id-back/600/380' : null,
      'selfieUrl': photos ? 'https://picsum.photos/seed/$id-selfie/400/500' : null,
      'livenessChallenge': legacy ? null : 'Muestra 3 dedos con la mano derecha y sostén un papel con el código 4821',
      'ocrMatched': photos ? true : null,
      'faceMatchScore': photos ? 0.91 : null,
      'livenessScore': photos ? 0.88 : null,
      'attempts': 1,
      'rejectionReason': reason,
      'reviewedById': status == 'APPROVED' || status == 'REJECTED' ? 'user_admin' : null,
      'reviewedAt': status == 'APPROVED' || status == 'REJECTED' ? created : null,
      'consentAt': created,
      'consentVersion': '2026-10',
      'mediaPurgedAt': null,
      'isLegacy': legacy,
      'createdAt': created,
      'updatedAt': created,
      'ciNumber': ci,
      'ocrData': photos ? {'text': 'CÉDULA DE IDENTIDAD', 'ciNumber': ci} : null,
    };
  }

  void _seedIdentityState() {
    _identities.addAll([
      // Los vendedores ya aprobados no repiten: verificación heredada.
      _seedIdentity('idv_legacy_1', 'user_1', 'SELLER', 'APPROVED', ci: '6123456', legacy: true, photos: false, daysAgo: 400),
      _seedIdentity('idv_31', 'user_31', 'SELLER', 'MANUAL_REVIEW', ci: '4876512', daysAgo: 1),
      _seedIdentity('idv_44', 'user_44', 'SELLER', 'MANUAL_REVIEW', ci: '7789012', daysAgo: 2),
      _seedIdentity('idv_63', 'user_63', 'RIDER', 'MANUAL_REVIEW', ci: '9012345', daysAgo: 1),
      // Mismo CI que user_63: el admin lo ve en «el mismo CI en otras cuentas».
      _seedIdentity('idv_20', 'user_20', 'SELLER', 'REJECTED', ci: '9012345', daysAgo: 30, reason: 'La selfie no coincide con el carnet'),
      _seedIdentity('idv_64', 'user_64', 'RIDER', 'APPROVED', ci: '5566778', daysAgo: 6),
    ]);
  }
}
