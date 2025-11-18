class Store {
  final String id;
  final String name;
  final String address;
  final String city;
  final String province;
  final String rating;
  final String mapsUrl;

  Store({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.province,
    required this.rating,
    required this.mapsUrl,
  });

  factory Store.fromJson(Map<String, dynamic> json) {
    String _safeString(dynamic value, String defaultValue) {
      if (value == null) return defaultValue;
      if (value is! String) return value.toString();
      return value.trim().isEmpty ? defaultValue : value.trim();
    }

    return Store(
      id: _safeString(json['id'], 'ID_UNKNOWN'),
      name: _safeString(json['nama'], 'Toko Tidak Diketahui'),
      address: _safeString(json['alamat_lengkap'], 'Alamat Tidak Tersedia'),
      city: _safeString(json['kota'], 'Kota Tidak Tersedia'),
      province: _safeString(json['provinsi'], 'Provinsi Tidak Tersedia'),
      rating: _safeString(json['rating'], 'Rating tidak tersedia'),
      mapsUrl: _safeString(json['maps'], ''),
    );
  }
}
