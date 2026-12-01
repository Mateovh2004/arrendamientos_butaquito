import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/datos_inventario.dart';

class InventarioService {
  InventarioService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<String>> escucharCodigosDeInmueblesAsignados(String usuarioId) {
    return _firestore
        .collection('inmuebles')
        .where('usuarioId', isEqualTo: usuarioId)
        .snapshots()
        .map((snapshot) {
          final codigos = snapshot.docs
              .map((documento) => documento.id)
              .toList();
          codigos.sort();
          return codigos;
        });
  }

  Future<String> crear(DatosInventario datos, String usuarioId) async {
    final documento = await _firestore.collection('inventarios').add({
      'codigo': datos.codigo,
      'direccion': datos.direccion,
      'fecha': datos.fecha,
      'descripcion': datos.descripcion,
      'tipo': datos.tipo,
      'usuarioId': usuarioId,
      'estado': 'borrador',
    });
    return documento.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> escucharInventarios({
    String? usuarioId,
  }) {
    Query<Map<String, dynamic>> consulta = _firestore.collection('inventarios');
    if (usuarioId != null) {
      consulta = consulta.where('usuarioId', isEqualTo: usuarioId);
    }
    return consulta.snapshots(includeMetadataChanges: true);
  }

  Future<void> actualizarInventario(
    String inventarioId,
    DatosInventario datos,
    Map<String, Map<String, dynamic>> detalle,
  ) {
    return _firestore.collection('inventarios').doc(inventarioId).update({
      'codigo': datos.codigo,
      'direccion': datos.direccion,
      'fecha': datos.fecha,
      'descripcion': datos.descripcion,
      'tipo': datos.tipo,
      'detalle': detalle,
    });
  }

  Future<void> finalizarInventario(String inventarioId) {
    return _firestore.collection('inventarios').doc(inventarioId).update({
      'estado': 'finalizado',
    });
  }
}
