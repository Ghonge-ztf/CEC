import 'dart:convert';

// agenda -> nombre; -> telefono

class Contacto {
  final int? id;
  final String nombre;
  final List<String> telefonos;
  final List<String> emails;
  final String? avatarPath;
  final String? empresa;
  final String? direccion;
  final String? fechaNacimiento;

  Contacto({
    this.id,
    required this.nombre,
    required this.telefonos,
    required this.emails,
    this.avatarPath,
    this.empresa,
    this.direccion,
    this.fechaNacimiento,
  });

  Map<String, dynamic> toMap() {
    final primaryTelefono = telefonos.isNotEmpty ? telefonos.first : null;
    final primaryEmail = emails.isNotEmpty ? emails.first : null;
    return {
      'id': id,
      'nombre': nombre,
      'telefono': primaryTelefono,
      'telefonos': jsonEncode(telefonos),
      'email': primaryEmail,
      'emails': jsonEncode(emails),
      'avatarPath': avatarPath,
      'empresa': empresa,
      'direccion': direccion,
      'fechaNacimiento': fechaNacimiento,
    };
  }

  factory Contacto.fromMap(Map<String, dynamic> map) {
    final telefonosFromJson = _decodeList(map['telefonos'] as String?);
    final telefonosLegacy =
        map['telefono'] != null ? [map['telefono'].toString()] : <String>[];
    final telefonos =
        telefonosFromJson.isNotEmpty ? telefonosFromJson : telefonosLegacy;

    final emailsFromJson = _decodeList(map['emails'] as String?);
    final emailsLegacy =
        map['email'] != null ? [map['email'].toString()] : <String>[];
    final emails = emailsFromJson.isNotEmpty ? emailsFromJson : emailsLegacy;

    return Contacto(
      id: map['id'],
      nombre: map['nombre'],
      telefonos: telefonos,
      emails: emails,
      avatarPath: map['avatarPath'],
      empresa: map['empresa'],
      direccion: map['direccion'],
      fechaNacimiento: map['fechaNacimiento'],
    );
  }

  @override
  String toString() {
    return 'Contacto{ id: $id, nombre: $nombre }';
  }
}

List<String> _decodeList(String? encoded) {
  if (encoded == null || encoded.isEmpty) return [];
  try {
    final decoded = jsonDecode(encoded);
    if (decoded is List) {
      return decoded.whereType<String>().toList();
    }
  } catch (_) {
    // ignore
  }
  return [];
}
