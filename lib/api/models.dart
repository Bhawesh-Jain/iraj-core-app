// What the Staff API answers, as its OpenAPI description gives it
// (Iraj Core: apps/web/lib/staff-api-field.ts and app-api.ts). Money in
// paise, times as ISO instants, a day as "YYYY-MM-DD" in India.
//
// Written by hand until the description with operation ids is live; then
// tool/update_api.sh generates the client and these give way to it.

typedef Json = Map<String, dynamic>;

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
int? _intOrNull(Object? v) => (v as num?)?.toInt();
DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String);
List<Json> _list(Object? v) => ((v as List?) ?? const []).cast<Json>();

class Place {
  const Place(this.lat, this.lng);
  final double lat;
  final double lng;

  static Place? from(Object? v) {
    if (v is! Map) return null;
    return Place((v['lat'] as num).toDouble(), (v['lng'] as num).toDouble());
  }
}

class Person {
  Person.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String? ?? '',
        email = j['email'] as String?;
  final String id;
  final String name;
  final String? email;
}

class Workspace {
  Workspace.fromJson(Json j)
      : slug = j['slug'] as String,
        name = j['name'] as String,
        available = j['available'] as bool? ?? true,
        uses = j['uses'] == null
            ? null
            : [for (final u in j['uses'] as List) '$u'];
  final String slug;
  final String name;
  final bool available;

  /// The app's parts the person uses here (`field`). Null from a server that
  /// doesn't say yet.
  final List<String>? uses;
}

class Me {
  Me.fromJson(Json j)
      : user = Person.fromJson(j['user'] as Json),
        workspaces = _list(j['workspaces']).map(Workspace.fromJson).toList();
  final Person user;
  final List<Workspace> workspaces;
}

class SignedIn {
  SignedIn.fromJson(Json j)
      : token = j['token'] as String,
        user = Person.fromJson(j['user'] as Json);
  final String token;
  final Person user;
}

class ShopCard {
  ShopCard.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        phone = j['phone'] as String?,
        city = j['city'] as String?,
        ownerName = j['ownerName'] as String?,
        kind = j['kind'] as String? ?? 'GENERAL',
        place = Place.from(j['place']),
        beat = j['beat'] as String?,
        approved = j['approved'] as bool? ?? false,
        metres = _intOrNull(j['metres']),
        visitedToday = j['visitedToday'] as bool? ?? false,
        owedPaise = _intOrNull(j['owedPaise']),
        lastOrderAt = _time(j['lastOrderAt']);
  final String id;
  final String name;
  final String? phone;
  final String? city;
  final String? ownerName;
  final String kind;
  final Place? place;
  final String? beat;
  final bool approved;

  /// Only from a search near the phone.
  final int? metres;

  /// Only on Today's list.
  final bool visitedToday;
  final int? owedPaise;
  final DateTime? lastOrderAt;
}

class Beat {
  Beat.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        shops = _list(j['shops']).map(ShopCard.fromJson).toList();
  final String id;
  final String name;
  final List<ShopCard> shops;
}

class OpenVisit {
  OpenVisit.fromJson(Json j)
      : id = j['id'] as String,
        shopId = j['shopId'] as String,
        shopName = j['shopName'] as String,
        startedAt = DateTime.parse(j['startedAt'] as String),
        offSite = j['offSite'] as bool? ?? false;
  final String id;
  final String shopId;
  final String shopName;
  final DateTime startedAt;
  final bool offSite;
}

class Today {
  Today.fromJson(Json j)
      : day = j['day'] as String,
        startedAt = _time((j['workingDay'] as Json?)?['startedAt']),
        endedAt = _time((j['workingDay'] as Json?)?['endedAt']),
        noticeAccepted = j['noticeAccepted'] as bool? ?? false,
        notice = j['notice'] as String? ?? '',
        trailEverySeconds = _int(j['trailEverySeconds']),
        targetPaise = _intOrNull((j['target'] as Json?)?['targetPaise']),
        achievedPaise = _intOrNull((j['target'] as Json?)?['achievedPaise']),
        beats = _list(j['beats']).map(Beat.fromJson).toList(),
        openVisit = j['openVisit'] == null
            ? null
            : OpenVisit.fromJson(j['openVisit'] as Json),
        visits = _int((j['totals'] as Json?)?['visits']),
        orderedPaise = _int((j['totals'] as Json?)?['orderedPaise']),
        collectedPaise = _int((j['totals'] as Json?)?['collectedPaise']),
        heldPaise = _int((j['totals'] as Json?)?['heldPaise']);
  final String day;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final bool noticeAccepted;
  final String notice;
  final int trailEverySeconds;
  final int? targetPaise;
  final int? achievedPaise;
  final List<Beat> beats;
  final OpenVisit? openVisit;
  final int visits;
  final int orderedPaise;
  final int collectedPaise;
  final int heldPaise;

  bool get started => startedAt != null && endedAt == null;
  bool get ended => endedAt != null;
}

class SheetItem {
  SheetItem.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        unit = j['unit'] as String,
        unitPaise = _int(j['unitPaise']);
  final String id;
  final String name;
  final String unit;
  final int unitPaise;
}

class Scheme {
  Scheme.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        itemId = j['itemId'] as String?;
  final String id;
  final String name;
  final String? itemId;
}

class Dues {
  Dues.fromJson(Json j)
      : totalPaise = _int(j['totalPaise']),
        over60Paise = _int(j['over60Paise']);
  final int totalPaise;
  final int over60Paise;
}

class ShopDetail {
  ShopDetail.fromJson(Json j)
      : shop = ShopCard.fromJson(j['shop'] as Json),
        items = _list((j['sheet'] as Json)['items'])
            .map(SheetItem.fromJson)
            .toList(),
        schemes = _list((j['sheet'] as Json)['schemes'])
            .map(Scheme.fromJson)
            .toList(),
        cashOnly = (j['sheet'] as Json)['cashOnly'] as bool? ?? false,
        creditLimitPaise =
            _intOrNull(((j['sheet'] as Json)['credit'] as Json?)?['limitPaise']),
        dues = j['dues'] == null ? null : Dues.fromJson(j['dues'] as Json);
  final ShopCard shop;
  final List<SheetItem> items;
  final List<Scheme> schemes;
  final bool cashOnly;
  final int? creditLimitPaise;
  final Dues? dues;
}

/// Why a visit ended without an order, as the server names them.
const noOrderReasons = <String, String>{
  'STOCKED': 'Has enough stock',
  'OWNER_AWAY': 'Owner not there',
  'CLOSED': 'Shop closed',
  'PRICE': 'Price or scheme',
  'OTHER': 'Other',
};

/// The kinds of shop, as the server names them.
const shopKinds = <String, String>{
  'KIRANA': 'Kirana',
  'COSMETICS': 'Cosmetics',
  'CHEMIST': 'Chemist',
  'SALON': 'Salon or parlour',
  'GENERAL': 'General store',
  'WHOLESALER': 'Wholesaler',
  'DISTRIBUTOR': 'Distributor',
  'OTHER': 'Other',
};

/// Ways money is taken at a shop.
const collectionMethods = <String, String>{
  'CASH': 'Cash',
  'UPI': 'UPI',
  'CHEQUE': 'Cheque',
  'BANK_TRANSFER': 'Bank transfer',
};

/// The person's own day: where the phone was, and the shops checked in at.
class MyTrail {
  MyTrail.fromJson(Json j)
      : startedAt = _time((j['workingDay'] as Json?)?['startedAt']),
        endedAt = _time((j['workingDay'] as Json?)?['endedAt']),
        metres = _int(j['metres']),
        steadyWithinM = _int(j['steadyWithinM']),
        points = [
          for (final p in _list(j['points']))
            (
              at: DateTime.parse(p['at'] as String),
              place: Place((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()),
              accuracyM: (p['accuracyM'] as num?)?.toDouble(),
            ),
        ],
        stops = [
          for (final s in _list(j['stops']))
            (
              shopName: s['shopName'] as String,
              at: DateTime.parse(s['at'] as String),
              place: Place.from(s['place']),
              offSite: s['offSite'] as bool? ?? false,
            ),
        ];
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int metres;
  final int steadyWithinM;
  final List<({DateTime at, Place place, double? accuracyM})> points;
  final List<({String shopName, DateTime at, Place? place, bool offSite})> stops;

  /// The points sure enough to draw, as the web draws them.
  List<Place> get steady => [
        for (final p in points)
          if ((p.accuracyM ?? 0) <= steadyWithinM) p.place,
      ];
}
