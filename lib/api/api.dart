import 'package:dio/dio.dart';

import '../config.dart';
import 'api_error.dart';
import 'models.dart';

/// Where the phone stands, sent with check-ins and new shops.
class Pin {
  const Pin(this.lat, this.lng, this.accuracyM);
  final double lat;
  final double lng;
  final double? accuracyM;
  Json toJson() => {'lat': lat, 'lng': lng, 'accuracyM': accuracyM};
}

class Line {
  const Line(this.itemId, this.quantity);
  final String itemId;
  final num quantity;
  Json toJson() => {'itemId': itemId, 'quantity': quantity};
}

/// The app's one way to Iraj Core: sign-in at /app/v1, a workspace's
/// Field Sales at /staff/v1/t/{slug}/field. No rule lives here: the
/// server decides everything, and its message is shown as it comes.
class Api {
  Api({String? token, this.onSignedOut})
      : _dio = Dio(
          BaseOptions(
            baseUrl: Config.apiBase,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 30),
            headers: {'X-Iraj-App-Version': Config.appVersion},
          ),
        ) {
    this.token = token;
  }

  final Dio _dio;
  final void Function()? onSignedOut;

  set token(String? value) {
    if (value == null) {
      _dio.options.headers.remove('Authorization');
    } else {
      _dio.options.headers['Authorization'] = 'Bearer $value';
    }
  }

  Future<Json> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return (res.data as Map?)?.cast<String, dynamic>() ?? {};
    } catch (e) {
      final error = ApiError.from(e);
      if (error.signedOut) onSignedOut?.call();
      throw error;
    }
  }

  // --- Signing in (/app/v1) ------------------------------------------------

  Future<void> sendCode(String email) =>
      _send('POST', '/app/v1/auth/send-code', body: {'email': email});

  Future<SignedIn> signIn({
    required String email,
    String? password,
    String? code,
    required String deviceName,
  }) async =>
      SignedIn.fromJson(await _send('POST', '/app/v1/auth/sign-in', body: {
        'email': email,
        if (password != null) 'password': password,
        if (code != null) 'code': code,
        'device': {'name': deviceName, 'platform': 'android'},
      }));

  Future<void> signOut() => _send('POST', '/app/v1/auth/sign-out');

  Future<Me> me() async => Me.fromJson(await _send('GET', '/app/v1/me'));

  // --- Field Sales (/staff/v1/t/{slug}/field) ------------------------------

  FieldApi field(String slug) => FieldApi._(this, '/staff/v1/t/$slug/field');
}

class FieldApi {
  FieldApi._(this._api, this._base);
  final Api _api;
  final String _base;

  Future<Json> _send(String method, String path,
          {Object? body, Map<String, dynamic>? query}) =>
      _api._send(method, '$_base$path', body: body, query: query);

  Future<Today> today() async => Today.fromJson(await _send('GET', '/today'));

  Future<void> startDay({required bool acceptNotice, Pin? pin}) =>
      _send('POST', '/day/start',
          body: {'acceptNotice': acceptNotice, 'pin': pin?.toJson()});

  Future<void> endDay() => _send('POST', '/day/end', body: <String, dynamic>{});

  Future<List<ShopCard>> findShops({String? q, Pin? near}) async {
    final answer = await _send('GET', '/shops', query: {
      if (q != null && q.isNotEmpty) 'q': q,
      if (near != null) 'near': '${near.lat},${near.lng}',
    });
    return ((answer['rows'] as List?) ?? const [])
        .cast<Json>()
        .map(ShopCard.fromJson)
        .toList();
  }

  Future<String> addShop({
    required String name,
    String? phone,
    String? ownerName,
    String? kind,
    String? notes,
    Pin? pin,
    bool anyway = false,
  }) async {
    final answer = await _send('POST', '/shops', body: {
      'name': name,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (ownerName != null && ownerName.isNotEmpty) 'ownerName': ownerName,
      if (kind != null) 'kind': kind,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      'pin': pin?.toJson(),
      'anyway': anyway,
    });
    return answer['id'] as String;
  }

  Future<void> addShopPhoto(String shopId, String path) async {
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(
        path,
        filename: 'shop.jpg',
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });
    await _send('POST', '/shops/$shopId/photos', body: form);
  }

  Future<ShopDetail> shop(String id) async =>
      ShopDetail.fromJson(await _send('GET', '/shops/$id'));

  /// Checks in; true when the phone was too far from the shop's pin.
  Future<({String id, bool offSite})> startVisit(String shopId, Pin? pin) async {
    final answer = await _send('POST', '/visits',
        body: {'shopId': shopId, 'pin': pin?.toJson()});
    return (id: answer['id'] as String, offSite: answer['offSite'] == true);
  }

  Future<void> endVisit(String visitId, {String? noOrderReason, String? notes}) =>
      _send('POST', '/visits/$visitId/end', body: {
        if (noOrderReason != null) 'noOrderReason': noOrderReason,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });

  /// Books an order; overLimit is the server's warning about credit, if any.
  Future<({int totalPaise, String? overLimit})> takeOrder(
      String shopId, String? visitId, List<Line> lines) async {
    final answer = await _send('POST', '/orders', body: {
      'shopId': shopId,
      'visitId': visitId,
      'lines': lines.map((l) => l.toJson()).toList(),
    });
    return (
      totalPaise: (answer['totalPaise'] as num).toInt(),
      overLimit: answer['overLimit'] as String?,
    );
  }

  /// Sells from the bag; the bill's number comes back.
  Future<String> sell(String shopId, String? visitId, List<Line> lines) async {
    final answer = await _send('POST', '/sell', body: {
      'shopId': shopId,
      'visitId': visitId,
      'lines': lines.map((l) => l.toJson()).toList(),
    });
    return answer['number'] as String;
  }

  /// The person's own trail on [day] ("YYYY-MM-DD"), today when null.
  Future<MyTrail> myTrail([String? day]) async => MyTrail.fromJson(
      await _send('GET', '/day/trail', query: {if (day != null) 'date': day}));

  /// Where the phone was, up to 500 points; the server keeps only those
  /// inside the started day, and a point sent twice once.
  Future<({int kept, int refused})> sendPoints(List<Json> points) async {
    final answer = await _send('POST', '/day/points', body: {'points': points});
    return (
      kept: (answer['kept'] as num).toInt(),
      refused: (answer['refused'] as num).toInt(),
    );
  }

  /// Today's beats, prices and schemes to keep for no signal, with the
  /// server's clock.
  Future<({Json copy, int now})> offlineCopy() async {
    final answer = await _send('GET', '/offline');
    return (copy: answer['copy'] as Json, now: (answer['now'] as num).toInt());
  }

  /// Visits made without signal; each comes back taken, there (sent before)
  /// or refused, with why.
  Future<List<({String key, String state, String? why})>> sendOfflineVisits(
      List<Json> visits) async {
    final answer = await _send('POST', '/offline-visits', body: {'visits': visits});
    return [
      for (final r in ((answer['results'] as List?) ?? const []).cast<Json>())
        (
          key: r['key'] as String,
          state: r['state'] as String,
          why: r['why'] as String?,
        ),
    ];
  }

  Future<({String receiptNumber, int leftPaise})> collect(
    String shopId,
    String? visitId, {
    required int amountPaise,
    required String method,
    String? reference,
  }) async {
    final answer = await _send('POST', '/collections', body: {
      'shopId': shopId,
      'visitId': visitId,
      'amountPaise': amountPaise,
      'method': method,
      'reference': reference,
    });
    return (
      receiptNumber: answer['receiptNumber'] as String,
      leftPaise: (answer['leftPaise'] as num).toInt(),
    );
  }
}
