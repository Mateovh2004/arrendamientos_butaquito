import 'package:flutter/foundation.dart';

import '../../../data/services/notificacion_local_service.dart';
import '../../../domain/models/datos_inventario.dart';
import '../../../domain/models/inventario.dart';
import '../../../repositories/datos_exception.dart';
import '../../../repositories/inventario_repository.dart';

class InventarioViewModel extends ChangeNotifier {
  InventarioViewModel(this._repository) {
    _repository.conexion.addListener(_notificarCambioDeConexion);
  }

  final InventarioRepository _repository;

  bool guardando = false;
  String? error;

  bool get conectado => _repository.conectado;

  bool get esAdmin => _repository.esAdmin;

  bool get esInventarista => _repository.esInventarista;

  bool get conexionVerificada => _repository.conexion.value != null;

  String get avisoConexion => conexionVerificada
      ? 'Sin conexión a internet. Se muestra la última copia local. Crear, guardar o enviar requiere conexión; lo escrito permanece en pantalla.'
      : 'Verificando conexión. Las acciones que requieren internet están desactivadas por ahora.';

  Stream<List<String>> codigosDeInmueblesAsignados(String usuarioId) =>
      _repository.codigosDeInmueblesAsignados(usuarioId);

  Future<String?> crear(DatosInventario datos, String usuarioId) async {
    if (!esInventarista) {
      error = 'Solo un inventarista puede crear inventarios.';
      notifyListeners();
      return null;
    }
    if (!conectado) {
      error = 'No hay conexión a internet. Conéctate para crear el inventario.';
      notifyListeners();
      return null;
    }
    _iniciarGuardado();
    try {
      return await _repository.crear(datos, usuarioId);
    } on DatosException catch (e) {
      error = e.mensaje;
      return null;
    } finally {
      _terminarGuardado();
    }
  }

  Future<bool> guardarDetalle({
    required String inventarioId,
    required DatosInventario datos,
    required Map<String, Map<String, String>> secciones,
    required Map<String, List<String>> fotosExistentes,
  }) async {
    if (!esInventarista) {
      error = 'Solo un inventarista puede modificar inventarios.';
      notifyListeners();
      return false;
    }
    if (!conectado) {
      error = 'No hay conexión a internet. Conéctate para guardar los cambios.';
      notifyListeners();
      return false;
    }
    _iniciarGuardado();
    try {
      await _repository.actualizarInventario(
        inventarioId: inventarioId,
        datos: datos,
        secciones: secciones,
        fotosExistentes: fotosExistentes,
      );
      return true;
    } on DatosException catch (e) {
      error = e.mensaje;
      return false;
    } finally {
      _terminarGuardado();
    }
  }

  Future<bool> finalizar(Inventario inventario) async {
    if (!esInventarista) {
      error = 'Solo un inventarista puede finalizar inventarios.';
      notifyListeners();
      return false;
    }
    if (inventario.finalizado) {
      error = 'Este inventario ya está finalizado.';
      notifyListeners();
      return false;
    }
    if (!inventario.completo) {
      error =
          'Completa el estado de Paredes, Cocina y Sala antes de finalizar.';
      notifyListeners();
      return false;
    }
    if (!conectado) {
      error =
          'No hay conexión a internet. Conéctate para finalizar el inventario.';
      notifyListeners();
      return false;
    }

    _iniciarGuardado();
    try {
      await _repository.finalizarInventario(inventario.id);
      return true;
    } on DatosException catch (e) {
      error = e.mensaje;
      return false;
    } finally {
      _terminarGuardado();
    }
  }

  Stream<List<Inventario>> inventariosDeCodigo(
    String usuarioId,
    String codigo,
  ) => _repository.inventariosDeCodigo(usuarioId, codigo);

  String? ultimoIdCorreoEnviado;

  Future<bool> enviarPorCorreo({
    required String destinatario,
    required String rolDestinatario,
    required String codigoInmueble,
    required bool inventarioFinalizado,
    Inventario? inventario,
    String mensajeAdicional = '',
  }) async {
    if (!esAdmin && !esInventarista) {
      error = 'No tienes permisos para enviar inventarios.';
      notifyListeners();
      return false;
    }
    if (!inventarioFinalizado) {
      error = 'El inventario debe estar finalizado antes de enviarse.';
      notifyListeners();
      return false;
    }
    if (!conectado) {
      error = 'No hay conexión a internet. Conéctate para enviar el correo.';
      notifyListeners();
      return false;
    }

    _iniciarGuardado();
    ultimoIdCorreoEnviado = null;
    try {
      final respuesta = await _repository.enviarInventarioPorCorreo(
        destinatario: destinatario,
        rolDestinatario: rolDestinatario,
        codigoInmueble: codigoInmueble,
        inventario: inventario,
        mensajeAdicional: mensajeAdicional,
      );
      ultimoIdCorreoEnviado = respuesta.id;
      await NotificacionLocalService.instance.mostrarNotificacionEnvio(
        codigoInmueble: codigoInmueble,
        destinatario: destinatario,
      );
      return true;
    } on DatosException catch (e) {
      error = e.mensaje;
      return false;
    } finally {
      _terminarGuardado();
    }
  }

  void _iniciarGuardado() {
    guardando = true;
    error = null;
    notifyListeners();
  }

  void _terminarGuardado() {
    guardando = false;
    notifyListeners();
  }

  void _notificarCambioDeConexion() => notifyListeners();

  @override
  void dispose() {
    _repository.conexion.removeListener(_notificarCambioDeConexion);
    _repository.dispose();
    super.dispose();
  }
}
