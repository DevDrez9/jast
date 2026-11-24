// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Identidad (rostro + carnet) y solicitudes de repartidor.

class IdentityActionResponseDto {
  const IdentityActionResponseDto({
    required this.id,
    required this.userId,
    required this.purpose,
    required this.provider,
    this.providerRef,
    required this.status,
    this.ciFrontUrl,
    this.ciBackUrl,
    this.selfieUrl,
    this.livenessChallenge,
    this.ocrMatched,
    this.faceMatchScore,
    this.livenessScore,
    required this.attempts,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    required this.consentAt,
    required this.consentVersion,
    this.mediaPurgedAt,
    required this.isLegacy,
    required this.createdAt,
    required this.updatedAt,
    required this.hasCiFront,
    required this.hasCiBack,
    required this.hasSelfie,
    required this.message,
    this.sessionUrl,
  });

  factory IdentityActionResponseDto.fromJson(Json json) => IdentityActionResponseDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        purpose: enumFromApi(IdentityPurpose.values, json['purpose'], IdentityPurpose.values.first),
        provider: asString(json['provider']),
        providerRef: asStringOrNull(json['providerRef']),
        status: enumFromApi(IdentityStatus.values, json['status'], IdentityStatus.values.first),
        ciFrontUrl: asStringOrNull(json['ciFrontUrl']),
        ciBackUrl: asStringOrNull(json['ciBackUrl']),
        selfieUrl: asStringOrNull(json['selfieUrl']),
        livenessChallenge: asStringOrNull(json['livenessChallenge']),
        ocrMatched: _boolN(json['ocrMatched']),
        faceMatchScore: _dblN(json['faceMatchScore']),
        livenessScore: _dblN(json['livenessScore']),
        attempts: asInt(json['attempts']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        consentAt: _date(json['consentAt']),
        consentVersion: asString(json['consentVersion']),
        mediaPurgedAt: asDate(json['mediaPurgedAt']),
        isLegacy: asBool(json['isLegacy']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        hasCiFront: asBool(json['hasCiFront']),
        hasCiBack: asBool(json['hasCiBack']),
        hasSelfie: asBool(json['hasSelfie']),
        message: asString(json['message']),
        sessionUrl: asStringOrNull(json['sessionUrl']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `SELLER`.
  final IdentityPurpose purpose;
  /// MANUAL (revisión del admin) o el proveedor configurado. Ej.: `MANUAL`.
  final String provider;
  final String? providerRef;
  /// PENDING (faltan fotos) → PROCESSING → MANUAL_REVIEW → APPROVED / REJECTED. Ej.: `PENDING`.
  final IdentityStatus status;
  final String? ciFrontUrl;
  final String? ciBackUrl;
  final String? selfieUrl;
  /// Gesto + código que deben verse en la selfie. Ej.: `Muestra 3 dedos y escribe el código 4821 en un papel`.
  final String? livenessChallenge;
  /// El OCR del carnet coincide con el CI declarado
  final bool? ocrMatched;
  final double? faceMatchScore;
  final double? livenessScore;
  /// Ej.: `0`.
  final int attempts;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime consentAt;
  /// Ej.: `2026-10`.
  final String consentVersion;
  /// Las fotos se borran IDENTITY_MEDIA_RETENTION_DAYS días después de la decisión
  final DateTime? mediaPurgedAt;
  /// Vendedor aprobado antes del módulo: no se le pide nada. Ej.: `False`.
  final bool isLegacy;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Ej.: `False`.
  final bool hasCiFront;
  /// Ej.: `False`.
  final bool hasCiBack;
  /// Ej.: `False`.
  final bool hasSelfie;
  /// Ej.: `Sube el anverso y reverso de tu carnet y la selfie`.
  final String message;
  final String? sessionUrl;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'purpose': purpose.api,
        'provider': provider,
        'providerRef': providerRef,
        'status': status.api,
        'ciFrontUrl': ciFrontUrl,
        'ciBackUrl': ciBackUrl,
        'selfieUrl': selfieUrl,
        'livenessChallenge': livenessChallenge,
        'ocrMatched': ocrMatched,
        'faceMatchScore': faceMatchScore,
        'livenessScore': livenessScore,
        'attempts': attempts,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'consentAt': _dateOut(consentAt),
        'consentVersion': consentVersion,
        'mediaPurgedAt': _dateOut(mediaPurgedAt),
        'isLegacy': isLegacy,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'hasCiFront': hasCiFront,
        'hasCiBack': hasCiBack,
        'hasSelfie': hasSelfie,
        'message': message,
        if (sessionUrl != null) 'sessionUrl': sessionUrl,
      };
}

class IdentityAdminDetailDto {
  const IdentityAdminDetailDto({
    required this.id,
    required this.userId,
    required this.purpose,
    required this.provider,
    this.providerRef,
    required this.status,
    this.ciFrontUrl,
    this.ciBackUrl,
    this.selfieUrl,
    this.livenessChallenge,
    this.ocrMatched,
    this.faceMatchScore,
    this.livenessScore,
    required this.attempts,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    required this.consentAt,
    required this.consentVersion,
    this.mediaPurgedAt,
    required this.isLegacy,
    required this.createdAt,
    required this.updatedAt,
    required this.hasCiFront,
    required this.hasCiBack,
    required this.hasSelfie,
    this.ciNumber,
    this.ocrData,
    required this.user,
    required this.sameCiInOtherAccounts,
  });

  factory IdentityAdminDetailDto.fromJson(Json json) => IdentityAdminDetailDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        purpose: enumFromApi(IdentityPurpose.values, json['purpose'], IdentityPurpose.values.first),
        provider: asString(json['provider']),
        providerRef: asStringOrNull(json['providerRef']),
        status: enumFromApi(IdentityStatus.values, json['status'], IdentityStatus.values.first),
        ciFrontUrl: asStringOrNull(json['ciFrontUrl']),
        ciBackUrl: asStringOrNull(json['ciBackUrl']),
        selfieUrl: asStringOrNull(json['selfieUrl']),
        livenessChallenge: asStringOrNull(json['livenessChallenge']),
        ocrMatched: _boolN(json['ocrMatched']),
        faceMatchScore: _dblN(json['faceMatchScore']),
        livenessScore: _dblN(json['livenessScore']),
        attempts: asInt(json['attempts']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        consentAt: _date(json['consentAt']),
        consentVersion: asString(json['consentVersion']),
        mediaPurgedAt: asDate(json['mediaPurgedAt']),
        isLegacy: asBool(json['isLegacy']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        hasCiFront: asBool(json['hasCiFront']),
        hasCiBack: asBool(json['hasCiBack']),
        hasSelfie: asBool(json['hasSelfie']),
        ciNumber: asStringOrNull(json['ciNumber']),
        ocrData: asJsonOrNull(json['ocrData']),
        user: IdentityUserDto.fromJson(asJson(json['user'])),
        sameCiInOtherAccounts: [for (final e in asJsonList(json['sameCiInOtherAccounts'])) SameCiDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `SELLER`.
  final IdentityPurpose purpose;
  /// MANUAL (revisión del admin) o el proveedor configurado. Ej.: `MANUAL`.
  final String provider;
  final String? providerRef;
  /// PENDING (faltan fotos) → PROCESSING → MANUAL_REVIEW → APPROVED / REJECTED. Ej.: `PENDING`.
  final IdentityStatus status;
  final String? ciFrontUrl;
  final String? ciBackUrl;
  final String? selfieUrl;
  /// Gesto + código que deben verse en la selfie. Ej.: `Muestra 3 dedos y escribe el código 4821 en un papel`.
  final String? livenessChallenge;
  /// El OCR del carnet coincide con el CI declarado
  final bool? ocrMatched;
  final double? faceMatchScore;
  final double? livenessScore;
  /// Ej.: `0`.
  final int attempts;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime consentAt;
  /// Ej.: `2026-10`.
  final String consentVersion;
  /// Las fotos se borran IDENTITY_MEDIA_RETENTION_DAYS días después de la decisión
  final DateTime? mediaPurgedAt;
  /// Vendedor aprobado antes del módulo: no se le pide nada. Ej.: `False`.
  final bool isLegacy;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Ej.: `False`.
  final bool hasCiFront;
  /// Ej.: `False`.
  final bool hasCiBack;
  /// Ej.: `False`.
  final bool hasSelfie;
  /// CI declarado (descifrado, solo admin) Ej.: `1234567`.
  final String? ciNumber;
  /// Resultado del OCR del anverso
  final Json? ocrData;
  final IdentityUserDto user;
  /// El mismo CI en otras cuentas
  final List<SameCiDto> sameCiInOtherAccounts;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'purpose': purpose.api,
        'provider': provider,
        'providerRef': providerRef,
        'status': status.api,
        'ciFrontUrl': ciFrontUrl,
        'ciBackUrl': ciBackUrl,
        'selfieUrl': selfieUrl,
        'livenessChallenge': livenessChallenge,
        'ocrMatched': ocrMatched,
        'faceMatchScore': faceMatchScore,
        'livenessScore': livenessScore,
        'attempts': attempts,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'consentAt': _dateOut(consentAt),
        'consentVersion': consentVersion,
        'mediaPurgedAt': _dateOut(mediaPurgedAt),
        'isLegacy': isLegacy,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'hasCiFront': hasCiFront,
        'hasCiBack': hasCiBack,
        'hasSelfie': hasSelfie,
        'ciNumber': ciNumber,
        'ocrData': ocrData,
        'user': user.toJson(),
        'sameCiInOtherAccounts': [for (final e in sameCiInOtherAccounts) e.toJson()],
      };
}

class IdentityReviewItemDto {
  const IdentityReviewItemDto({
    required this.id,
    required this.userId,
    required this.purpose,
    required this.provider,
    this.providerRef,
    required this.status,
    this.ciFrontUrl,
    this.ciBackUrl,
    this.selfieUrl,
    this.livenessChallenge,
    this.ocrMatched,
    this.faceMatchScore,
    this.livenessScore,
    required this.attempts,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    required this.consentAt,
    required this.consentVersion,
    this.mediaPurgedAt,
    required this.isLegacy,
    required this.createdAt,
    required this.updatedAt,
    required this.hasCiFront,
    required this.hasCiBack,
    required this.hasSelfie,
    required this.user,
  });

  factory IdentityReviewItemDto.fromJson(Json json) => IdentityReviewItemDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        purpose: enumFromApi(IdentityPurpose.values, json['purpose'], IdentityPurpose.values.first),
        provider: asString(json['provider']),
        providerRef: asStringOrNull(json['providerRef']),
        status: enumFromApi(IdentityStatus.values, json['status'], IdentityStatus.values.first),
        ciFrontUrl: asStringOrNull(json['ciFrontUrl']),
        ciBackUrl: asStringOrNull(json['ciBackUrl']),
        selfieUrl: asStringOrNull(json['selfieUrl']),
        livenessChallenge: asStringOrNull(json['livenessChallenge']),
        ocrMatched: _boolN(json['ocrMatched']),
        faceMatchScore: _dblN(json['faceMatchScore']),
        livenessScore: _dblN(json['livenessScore']),
        attempts: asInt(json['attempts']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        consentAt: _date(json['consentAt']),
        consentVersion: asString(json['consentVersion']),
        mediaPurgedAt: asDate(json['mediaPurgedAt']),
        isLegacy: asBool(json['isLegacy']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        hasCiFront: asBool(json['hasCiFront']),
        hasCiBack: asBool(json['hasCiBack']),
        hasSelfie: asBool(json['hasSelfie']),
        user: IdentityUserDto.fromJson(asJson(json['user'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `SELLER`.
  final IdentityPurpose purpose;
  /// MANUAL (revisión del admin) o el proveedor configurado. Ej.: `MANUAL`.
  final String provider;
  final String? providerRef;
  /// PENDING (faltan fotos) → PROCESSING → MANUAL_REVIEW → APPROVED / REJECTED. Ej.: `PENDING`.
  final IdentityStatus status;
  final String? ciFrontUrl;
  final String? ciBackUrl;
  final String? selfieUrl;
  /// Gesto + código que deben verse en la selfie. Ej.: `Muestra 3 dedos y escribe el código 4821 en un papel`.
  final String? livenessChallenge;
  /// El OCR del carnet coincide con el CI declarado
  final bool? ocrMatched;
  final double? faceMatchScore;
  final double? livenessScore;
  /// Ej.: `0`.
  final int attempts;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime consentAt;
  /// Ej.: `2026-10`.
  final String consentVersion;
  /// Las fotos se borran IDENTITY_MEDIA_RETENTION_DAYS días después de la decisión
  final DateTime? mediaPurgedAt;
  /// Vendedor aprobado antes del módulo: no se le pide nada. Ej.: `False`.
  final bool isLegacy;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Ej.: `False`.
  final bool hasCiFront;
  /// Ej.: `False`.
  final bool hasCiBack;
  /// Ej.: `False`.
  final bool hasSelfie;
  final IdentityUserDto user;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'purpose': purpose.api,
        'provider': provider,
        'providerRef': providerRef,
        'status': status.api,
        'ciFrontUrl': ciFrontUrl,
        'ciBackUrl': ciBackUrl,
        'selfieUrl': selfieUrl,
        'livenessChallenge': livenessChallenge,
        'ocrMatched': ocrMatched,
        'faceMatchScore': faceMatchScore,
        'livenessScore': livenessScore,
        'attempts': attempts,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'consentAt': _dateOut(consentAt),
        'consentVersion': consentVersion,
        'mediaPurgedAt': _dateOut(mediaPurgedAt),
        'isLegacy': isLegacy,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'hasCiFront': hasCiFront,
        'hasCiBack': hasCiBack,
        'hasSelfie': hasSelfie,
        'user': user.toJson(),
      };
}

class IdentityReviewPageDto {
  const IdentityReviewPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory IdentityReviewPageDto.fromJson(Json json) => IdentityReviewPageDto(
        data: [for (final e in asJsonList(json['data'])) IdentityReviewItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<IdentityReviewItemDto> data;
  /// Ej.: `3`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class IdentityUserDto {
  const IdentityUserDto({
    required this.id,
    required this.email,
    this.displayName,
    required this.phone,
  });

  factory IdentityUserDto.fromJson(Json json) => IdentityUserDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asStringOrNull(json['displayName']),
        phone: asString(json['phone']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `daniela@gmail.com`.
  final String email;
  /// Ej.: `Daniela Rojas`.
  final String? displayName;
  /// Ej.: `70000000`.
  final String phone;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
      };
}

class IdentityVerificationDto {
  const IdentityVerificationDto({
    required this.id,
    required this.userId,
    required this.purpose,
    required this.provider,
    this.providerRef,
    required this.status,
    this.ciFrontUrl,
    this.ciBackUrl,
    this.selfieUrl,
    this.livenessChallenge,
    this.ocrMatched,
    this.faceMatchScore,
    this.livenessScore,
    required this.attempts,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    required this.consentAt,
    required this.consentVersion,
    this.mediaPurgedAt,
    required this.isLegacy,
    required this.createdAt,
    required this.updatedAt,
    required this.hasCiFront,
    required this.hasCiBack,
    required this.hasSelfie,
  });

  factory IdentityVerificationDto.fromJson(Json json) => IdentityVerificationDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        purpose: enumFromApi(IdentityPurpose.values, json['purpose'], IdentityPurpose.values.first),
        provider: asString(json['provider']),
        providerRef: asStringOrNull(json['providerRef']),
        status: enumFromApi(IdentityStatus.values, json['status'], IdentityStatus.values.first),
        ciFrontUrl: asStringOrNull(json['ciFrontUrl']),
        ciBackUrl: asStringOrNull(json['ciBackUrl']),
        selfieUrl: asStringOrNull(json['selfieUrl']),
        livenessChallenge: asStringOrNull(json['livenessChallenge']),
        ocrMatched: _boolN(json['ocrMatched']),
        faceMatchScore: _dblN(json['faceMatchScore']),
        livenessScore: _dblN(json['livenessScore']),
        attempts: asInt(json['attempts']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        consentAt: _date(json['consentAt']),
        consentVersion: asString(json['consentVersion']),
        mediaPurgedAt: asDate(json['mediaPurgedAt']),
        isLegacy: asBool(json['isLegacy']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        hasCiFront: asBool(json['hasCiFront']),
        hasCiBack: asBool(json['hasCiBack']),
        hasSelfie: asBool(json['hasSelfie']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `SELLER`.
  final IdentityPurpose purpose;
  /// MANUAL (revisión del admin) o el proveedor configurado. Ej.: `MANUAL`.
  final String provider;
  final String? providerRef;
  /// PENDING (faltan fotos) → PROCESSING → MANUAL_REVIEW → APPROVED / REJECTED. Ej.: `PENDING`.
  final IdentityStatus status;
  final String? ciFrontUrl;
  final String? ciBackUrl;
  final String? selfieUrl;
  /// Gesto + código que deben verse en la selfie. Ej.: `Muestra 3 dedos y escribe el código 4821 en un papel`.
  final String? livenessChallenge;
  /// El OCR del carnet coincide con el CI declarado
  final bool? ocrMatched;
  final double? faceMatchScore;
  final double? livenessScore;
  /// Ej.: `0`.
  final int attempts;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime consentAt;
  /// Ej.: `2026-10`.
  final String consentVersion;
  /// Las fotos se borran IDENTITY_MEDIA_RETENTION_DAYS días después de la decisión
  final DateTime? mediaPurgedAt;
  /// Vendedor aprobado antes del módulo: no se le pide nada. Ej.: `False`.
  final bool isLegacy;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Ej.: `False`.
  final bool hasCiFront;
  /// Ej.: `False`.
  final bool hasCiBack;
  /// Ej.: `False`.
  final bool hasSelfie;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'purpose': purpose.api,
        'provider': provider,
        'providerRef': providerRef,
        'status': status.api,
        'ciFrontUrl': ciFrontUrl,
        'ciBackUrl': ciBackUrl,
        'selfieUrl': selfieUrl,
        'livenessChallenge': livenessChallenge,
        'ocrMatched': ocrMatched,
        'faceMatchScore': faceMatchScore,
        'livenessScore': livenessScore,
        'attempts': attempts,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'consentAt': _dateOut(consentAt),
        'consentVersion': consentVersion,
        'mediaPurgedAt': _dateOut(mediaPurgedAt),
        'isLegacy': isLegacy,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'hasCiFront': hasCiFront,
        'hasCiBack': hasCiBack,
        'hasSelfie': hasSelfie,
      };
}

class MyRiderApplicationDto {
  const MyRiderApplicationDto({
    this.application,
    required this.identity,
  });

  factory MyRiderApplicationDto.fromJson(Json json) => MyRiderApplicationDto(
        application: json['application'] is Map ? RiderApplicationEntity.fromJson(asJson(json['application'])) : null,
        identity: [for (final e in asJsonList(json['identity'])) IdentityVerificationDto.fromJson(e)],
      );

  /// null si todavía no la empezó
  final RiderApplicationEntity? application;
  /// Última verificación de cada propósito (si ya verificó como vendedor no repite)
  final List<IdentityVerificationDto> identity;

  Json toJson() => {
        'application': application?.toJson(),
        'identity': [for (final e in identity) e.toJson()],
      };
}

class RiderApplicationAdminItemDto {
  const RiderApplicationAdminItemDto({
    required this.id,
    required this.userId,
    required this.status,
    required this.riderType,
    required this.department,
    required this.city,
    required this.vehicleType,
    this.licensePlate,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.identityVerificationId,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    this.submittedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.user,
    this.identityStatus,
  });

  factory RiderApplicationAdminItemDto.fromJson(Json json) => RiderApplicationAdminItemDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        status: enumFromApi(RiderApplicationStatus.values, json['status'], RiderApplicationStatus.values.first),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        vehicleType: asString(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        emergencyContactName: asStringOrNull(json['emergencyContactName']),
        emergencyContactPhone: asStringOrNull(json['emergencyContactPhone']),
        identityVerificationId: asStringOrNull(json['identityVerificationId']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        submittedAt: asDate(json['submittedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        user: IdentityUserDto.fromJson(asJson(json['user'])),
        identityStatus: enumFromApiOrNull(IdentityStatus.values, json['identityStatus']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `DRAFT`.
  final RiderApplicationStatus status;
  /// Ej.: `STANDARD`.
  final RiderType riderType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `El Alto`.
  final String city;
  /// Ej.: `MOTO`.
  final String vehicleType;
  /// Ej.: `1234-ABC`.
  final String? licensePlate;
  /// Ej.: `María Quispe`.
  final String? emergencyContactName;
  /// Ej.: `71111111`.
  final String? emergencyContactPhone;
  final String? identityVerificationId;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  final DateTime? submittedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final IdentityUserDto user;
  /// APPROVED si ya tiene la identidad aprobada; null si no. Ej.: `APPROVED`.
  final IdentityStatus? identityStatus;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'status': status.api,
        'riderType': riderType.api,
        'department': department.api,
        'city': city,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'identityVerificationId': identityVerificationId,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'submittedAt': _dateOut(submittedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'user': user.toJson(),
        'identityStatus': identityStatus?.api,
      };
}

class RiderApplicationEntity {
  const RiderApplicationEntity({
    required this.id,
    required this.userId,
    required this.status,
    required this.riderType,
    required this.department,
    required this.city,
    required this.vehicleType,
    this.licensePlate,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.identityVerificationId,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    this.submittedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RiderApplicationEntity.fromJson(Json json) => RiderApplicationEntity(
        id: asString(json['id']),
        userId: asString(json['userId']),
        status: enumFromApi(RiderApplicationStatus.values, json['status'], RiderApplicationStatus.values.first),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        vehicleType: asString(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        emergencyContactName: asStringOrNull(json['emergencyContactName']),
        emergencyContactPhone: asStringOrNull(json['emergencyContactPhone']),
        identityVerificationId: asStringOrNull(json['identityVerificationId']),
        rejectionReason: asStringOrNull(json['rejectionReason']),
        reviewedById: asStringOrNull(json['reviewedById']),
        reviewedAt: asDate(json['reviewedAt']),
        submittedAt: asDate(json['submittedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `DRAFT`.
  final RiderApplicationStatus status;
  /// Ej.: `STANDARD`.
  final RiderType riderType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `El Alto`.
  final String city;
  /// Ej.: `MOTO`.
  final String vehicleType;
  /// Ej.: `1234-ABC`.
  final String? licensePlate;
  /// Ej.: `María Quispe`.
  final String? emergencyContactName;
  /// Ej.: `71111111`.
  final String? emergencyContactPhone;
  final String? identityVerificationId;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  final DateTime? submittedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'status': status.api,
        'riderType': riderType.api,
        'department': department.api,
        'city': city,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'identityVerificationId': identityVerificationId,
        'rejectionReason': rejectionReason,
        'reviewedById': reviewedById,
        'reviewedAt': _dateOut(reviewedAt),
        'submittedAt': _dateOut(submittedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class RiderApplicationPageDto {
  const RiderApplicationPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory RiderApplicationPageDto.fromJson(Json json) => RiderApplicationPageDto(
        data: [for (final e in asJsonList(json['data'])) RiderApplicationAdminItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<RiderApplicationAdminItemDto> data;
  /// Ej.: `2`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class SameCiDto {
  const SameCiDto({
    required this.id,
    required this.userId,
    required this.status,
    required this.purpose,
  });

  factory SameCiDto.fromJson(Json json) => SameCiDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        status: enumFromApi(IdentityStatus.values, json['status'], IdentityStatus.values.first),
        purpose: enumFromApi(IdentityPurpose.values, json['purpose'], IdentityPurpose.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `REJECTED`.
  final IdentityStatus status;
  /// Ej.: `RIDER`.
  final IdentityPurpose purpose;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'status': status.api,
        'purpose': purpose.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class IdentityDecisionDto {
  const IdentityDecisionDto({
    required this.decision,
    this.reason,
  });

  final IdentityStatus decision;
  /// Ej.: `La selfie no coincide con la foto del carnet`.
  final String? reason;

  Json toJson() => {
        'decision': decision.api,
        if (reason != null) 'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RejectApplicationDto {
  const RejectApplicationDto({
    required this.reason,
    this.needsChanges,
  });

  /// Ej.: `Falta la placa del vehículo`.
  final String reason;
  /// true = puede corregir y reenviar (NEEDS_CHANGES); false = rechazo definitivo
  final bool? needsChanges;

  Json toJson() => {
        'reason': reason,
        if (needsChanges != null) 'needsChanges': needsChanges,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RiderApplicationDto {
  const RiderApplicationDto({
    this.riderType,
    required this.department,
    required this.city,
    required this.vehicleType,
    this.licensePlate,
    this.emergencyContactName,
    this.emergencyContactPhone,
  });

  /// PRIORITY: un paquete directo tienda → comprador. STANDARD: rutas del depósito.
  final RiderType? riderType;
  final BolivianDepartment department;
  /// Ej.: `El Alto`.
  final String city;
  /// Ej.: `Moto`.
  final String vehicleType;
  /// Ej.: `1234ABC`.
  final String? licensePlate;
  /// Ej.: `María Quispe`.
  final String? emergencyContactName;
  /// Ej.: `70000002`.
  final String? emergencyContactPhone;

  Json toJson() => {
        if (riderType != null) 'riderType': riderType!.api,
        'department': department.api,
        'city': city,
        'vehicleType': vehicleType,
        if (licensePlate != null) 'licensePlate': licensePlate,
        if (emergencyContactName != null) 'emergencyContactName': emergencyContactName,
        if (emergencyContactPhone != null) 'emergencyContactPhone': emergencyContactPhone,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class StartIdentityDto {
  const StartIdentityDto({
    required this.purpose,
    required this.ciNumber,
    required this.consent,
  });

  /// Ej.: `RIDER`.
  final IdentityPurpose purpose;
  /// Número de carnet (CI) declarado. Ej.: `1234567`.
  final String ciNumber;
  /// Consentimiento para tratar su imagen y datos del carnet. Ej.: `True`.
  final bool consent;

  Json toJson() => {
        'purpose': purpose.api,
        'ciNumber': ciNumber,
        'consent': consent,
      };
}
