typedef Json = Map<String, dynamic>;

Json asJson(Object? o) => (o as Map).cast<String, dynamic>();
List<Json> jsonList(Object? o) => ((o as List?) ?? const []).map(asJson).toList(growable: false);
List<String> strList(Object? o) => ((o as List?) ?? const []).map((e) => e as String).toList(growable: false);
int asInt(Object? o) => (o as num).toInt();
int? asIntN(Object? o) => (o as num?)?.toInt();
