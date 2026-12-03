import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/services/connectivity_service.dart';
import '../data/services/inventario_service.dart';
import '../data/services/local_database_service.dart';
import '../domain/models/datos_inventario.dart';
import '../domain/models/inventario.dart';
import 'datos_exception.dart';
import '../data/services/gmail_api_service.dart';
import '../domain/models/correo_gmail.dart';

class InventarioRepository {
  InventarioRepository(
    this._servicio, {
    required this.rol,
    LocalDatabaseService? baseLocal,
    ConnectivityService? conectividad,
    GmailApiService? gmailService,
  }) : _baseLocal = baseLocal ?? LocalDatabaseService.instance,
       _conectividad = conectividad ?? ConnectivityService(),
       _gmailService = gmailService ?? GmailApiService() {
    _suscripcionConectividad = _conectividad.changes.listen(
      _actualizarDisponibilidadDeRed,
      onError: (Object error, StackTrace stackTrace) {
        _actualizarDisponibilidadDeRed(false);
      },
    );
  }

  final InventarioService _servicio;
  final LocalDatabaseService _baseLocal;
  final ConnectivityService _conectividad;
  final GmailApiService _gmailService;
  final String rol;
  final ValueNotifier<bool?> conexion = ValueNotifier(null);
  late final StreamSubscription<bool> _suscripcionConectividad;
  Completer<void> _cambioConectividad = Completer<void>();
  bool? _interfazDisponible;
  bool _disposed = false;

  bool get conectado => conexion.value == true;
  bool get esAdmin => rol == 'administrador';
  bool get esInventarista => rol == 'inventarista';

  Timer? _confirmacionInternet;

  Stream<List<String>> codigosDeInmueblesAsignados(String usuarioId) =>
      _servicio.escucharCodigosDeInmueblesAsignados(usuarioId);

  Future<String> crear(DatosInventario datos, String usuarioId) {
    if (!esInventarista) {
      throw const DatosException(
        'Solo un inventarista puede crear inventarios.',
      );
    }
    return _traducir(
      () => _servicio
          .crear(datos, usuarioId)
          .timeout(const Duration(seconds: 10)),
    );
  }

  Stream<List<String>> codigosInmuebles(String usuarioId) async* {
    yield await _baseLocal
        .leerCodigosInmuebles(usuarioId, rol)
        .timeout(const Duration(seconds: 5));

    while (!_disposed) {
      try {
        if (esAdmin) {
          await for (final snapshot in _servicio.escucharInventarios()) {
            await _guardarSnapshot(usuarioId, snapshot);
            yield await _baseLocal
                .leerCodigosInmuebles(usuarioId, rol)
                .timeout(const Duration(seconds: 5));
          }
        } else {
          await for (final codigos in _escucharCodigosInmueblesCombinados(
            usuarioId,
          )) {
            yield codigos;
          }
        }
      } on FirebaseException catch (error) {
        if (!_esErrorDeConexion(error)) rethrow;
        _marcarSinConexion();
        yield await _baseLocal.leerCodigosInmuebles(usuarioId, rol);
      }
      await _esperarReintento();
    }
  }

  Stream<List<String>> _escucharCodigosInmueblesCombinados(
    String usuarioId,
  ) async* {
    final cambios = StreamController<void>();
    List<String>? codigosAsignados;
    QuerySnapshot<Map<String, dynamic>>? snapshotInventarios;
    var asignacionesPendientes = false;
    var inventariosPendientes = false;

    final suscripcionAsignaciones = _servicio
        .escucharCodigosDeInmueblesAsignados(usuarioId)
        .listen(
          (codigos) {
            codigosAsignados = codigos;
            asignacionesPendientes = true;
            cambios.add(null);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!cambios.isClosed) cambios.addError(error, stackTrace);
          },
        );
    final suscripcionInventarios = _servicio
        .escucharInventarios(usuarioId: usuarioId)
        .listen(
          (snapshot) {
            snapshotInventarios = snapshot;
            inventariosPendientes = true;
            cambios.add(null);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!cambios.isClosed) cambios.addError(error, stackTrace);
          },
        );

    try {
      await for (final _ in cambios.stream) {
        final asignacionesActuales = codigosAsignados;
        if (asignacionesPendientes && asignacionesActuales != null) {
          asignacionesPendientes = false;
          await _baseLocal.reemplazarInmueblesAsignados(
            usuarioId: usuarioId,
            rol: rol,
            codigos: asignacionesActuales,
          );
        }

        final inventariosActuales = snapshotInventarios;
        if (inventariosPendientes && inventariosActuales != null) {
          inventariosPendientes = false;
          await _guardarSnapshot(usuarioId, inventariosActuales);
        }

        if (asignacionesActuales != null && inventariosActuales != null) {
          yield await _baseLocal
              .leerCodigosInmuebles(usuarioId, rol)
              .timeout(const Duration(seconds: 5));
        }
      }
    } finally {
      await suscripcionAsignaciones.cancel();
      await suscripcionInventarios.cancel();
      await cambios.close();
    }
  }

  Stream<List<Inventario>> inventariosDeCodigo(
    String usuarioId,
    String codigo,
  ) async* {
    yield _filtrarPorCodigo(
      await _baseLocal
          .leerInventarios(usuarioId, rol)
          .timeout(const Duration(seconds: 5)),
      codigo,
    );

    while (!_disposed) {
      try {
        await for (final snapshot in _servicio.escucharInventarios(
          usuarioId: esAdmin ? null : usuarioId,
        )) {
          await _guardarSnapshot(usuarioId, snapshot);
          yield _filtrarPorCodigo(
            await _baseLocal
                .leerInventarios(usuarioId, rol)
                .timeout(const Duration(seconds: 5)),
            codigo,
          );
        }
      } on FirebaseException catch (error) {
        if (!_esErrorDeConexion(error)) rethrow;
        _marcarSinConexion();
        yield _filtrarPorCodigo(
          await _baseLocal.leerInventarios(usuarioId, rol),
          codigo,
        );
      }
      await _esperarReintento();
    }
  }

  Future<void> actualizarInventario({
    required String inventarioId,
    required DatosInventario datos,
    required Map<String, Map<String, String>> secciones,
    required Map<String, List<String>> fotosExistentes,
  }) {
    if (!esInventarista) {
      throw const DatosException(
        'Solo un inventarista puede modificar inventarios.',
      );
    }
    return _traducir(() async {
      final detalle = <String, Map<String, dynamic>>{};

      for (final seccion in secciones.entries) {
        final urls = List<String>.from(fotosExistentes[seccion.key] ?? []);
        detalle[seccion.key] = {...seccion.value, 'fotos': urls};
      }

      await _servicio
          .actualizarInventario(inventarioId, datos, detalle)
          .timeout(const Duration(seconds: 10));
    });
  }

  Future<void> finalizarInventario(String inventarioId) {
    if (!esInventarista) {
      throw const DatosException(
        'Solo un inventarista puede finalizar inventarios.',
      );
    }
    return _traducir(
      () => _servicio
          .finalizarInventario(inventarioId)
          .timeout(const Duration(seconds: 10)),
    );
  }

  Future<CorreoGmailResponse> enviarInventarioPorCorreo({
    required String destinatario,
    required String rolDestinatario,
    required String codigoInmueble,
    Inventario? inventario,
    String mensajeAdicional = '',
  }) async {
    if (!esAdmin && !esInventarista) {
      throw const DatosException('No tienes permisos para enviar inventarios.');
    }
    final respuesta = await _gmailService.enviarInventario(
      destinatario: destinatario,
      rolDestinatario: rolDestinatario,
      codigoInmueble: codigoInmueble,
      inventario: inventario,
      mensajeAdicional: mensajeAdicional,
    );
    _confirmarConexion();
    return respuesta;
  }

  Future<void> _guardarSnapshot(
    String usuarioId,
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    final documentos = snapshot.docs
        .map((documento) => {...documento.data(), 'documentId': documento.id})
        .toList();
    final desdeCache = snapshot.metadata.isFromCache;
    if (desdeCache) {
      _marcarSinConexion();
    } else {
      _confirmarConexion();
    }

    if (desdeCache) {
      await _baseLocal.combinarInventariosCache(
        usuarioId: usuarioId,
        rol: rol,
        inventarios: documentos,
      );
    } else {
      await _baseLocal.reemplazarInventarios(
        usuarioId: usuarioId,
        rol: rol,
        inventarios: documentos,
      );
    }
  }

  List<Inventario> _filtrarPorCodigo(
    List<Map<String, dynamic>> documentos,
    String codigo,
  ) => documentos.where((documento) => documento['codigo'] == codigo).map((
    documento,
  ) {
    final id = documento['documentId'];
    if (id is! String) {
      throw const FormatException('El ID del inventario no es válido.');
    }
    return Inventario.fromMap(id, documento);
  }).toList();

  Future<T> _traducir<T>(Future<T> Function() accion) async {
    try {
      final resultado = await accion();
      _confirmarConexion();
      return resultado;
    } on TimeoutException {
      _marcarSinConexion();
      throw const DatosException(
        'La solicitud tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } on FirebaseException catch (error) {
      if (_esErrorDeConexion(error)) {
        _marcarSinConexion();
        throw const DatosException(
          'Sin conexión a internet. El inventario no se guardó; tus datos siguen en pantalla.',
        );
      }
      _confirmarConexion();
      throw DatosException('No se pudo guardar el inventario (${error.code}).');
    }
  }

  void _confirmarConexion() {
    _confirmacionInternet?.cancel();
    _confirmacionInternet = null;
    if (!_disposed) conexion.value = true;
  }

  void _actualizarDisponibilidadDeRed(bool disponible) {
    if (_disposed) return;
    if (_interfazDisponible != disponible) {
      _interfazDisponible = disponible;
      final cambio = _cambioConectividad;
      _cambioConectividad = Completer<void>();
      if (!cambio.isCompleted) cambio.complete();
    }
    if (!disponible) {
      _marcarSinConexion();
    } else if (conexion.value == false) {
      conexion.value = null;
      _esperarConfirmacionInternet();
    } else if (conexion.value == null) {
      _esperarConfirmacionInternet();
    }
  }

  void _marcarSinConexion() {
    _confirmacionInternet?.cancel();
    _confirmacionInternet = null;
    if (!_disposed) conexion.value = false;
  }

  void _esperarConfirmacionInternet() {
    if (_confirmacionInternet != null) return;
    _confirmacionInternet = Timer(const Duration(seconds: 8), () {
      _confirmacionInternet = null;
      if (!_disposed && conexion.value != true) conexion.value = false;
    });
  }

  Future<void> _esperarReintento() async {
    if (_disposed) return;
    if (_interfazDisponible == false) {
      await _cambioConectividad.future;
    } else {
      await Future<void>.delayed(const Duration(seconds: 8));
    }
  }

  bool _esErrorDeConexion(FirebaseException error) =>
      error.code == 'unavailable' ||
      error.code == 'deadline-exceeded' ||
      error.code == 'network-request-failed';

  void dispose() {
    _disposed = true;
    _confirmacionInternet?.cancel();
    if (!_cambioConectividad.isCompleted) _cambioConectividad.complete();
    unawaited(_suscripcionConectividad.cancel());
    conexion.dispose();
  }
}
