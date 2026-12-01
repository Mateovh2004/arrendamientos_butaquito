import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class LocalDatabaseService {
  LocalDatabaseService._();

  static final instance = LocalDatabaseService._();

  Future<Database>? _database;

  Future<Database> get _db => _database ??= _abrir();

  Future<Database> _abrir() async {
    final databasePath = path.join(
      await getDatabasesPath(),
      'arrendamientos_butaquito.db',
    );
    return openDatabase(
      databasePath,
      version: 2,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE inmuebles_cache (
            usuario_id TEXT NOT NULL,
            rol TEXT NOT NULL,
            codigo TEXT NOT NULL,
            direccion TEXT NOT NULL,
            PRIMARY KEY (usuario_id, rol, codigo)
          )
        ''');
        await database.execute('''
          CREATE TABLE inmuebles_asignados_cache (
            usuario_id TEXT NOT NULL,
            rol TEXT NOT NULL,
            codigo TEXT NOT NULL,
            PRIMARY KEY (usuario_id, rol, codigo)
          )
        ''');
        await database.execute('''
          CREATE TABLE inventarios_cache (
            usuario_id TEXT NOT NULL,
            rol TEXT NOT NULL,
            id TEXT NOT NULL,
            codigo TEXT NOT NULL,
            contenido TEXT NOT NULL,
            PRIMARY KEY (usuario_id, rol, id)
          )
        ''');
        await database.execute('''
          CREATE TABLE usuarios_cache (
            usuario_id TEXT PRIMARY KEY,
            perfil TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute('''
            CREATE TABLE inmuebles_asignados_cache (
              usuario_id TEXT NOT NULL,
              rol TEXT NOT NULL,
              codigo TEXT NOT NULL,
              PRIMARY KEY (usuario_id, rol, codigo)
            )
          ''');
        }
      },
    );
  }

  Future<List<String>> leerCodigosInmuebles(
    String usuarioId,
    String rol,
  ) async {
    final filas = await (await _db).query(
      'inmuebles_cache',
      columns: ['codigo'],
      where: 'usuario_id = ? AND rol = ?',
      whereArgs: [usuarioId, rol],
      orderBy: 'codigo',
    );
    return filas.map((fila) => fila['codigo']! as String).toList();
  }

  Future<void> reemplazarInmueblesAsignados({
    required String usuarioId,
    required String rol,
    required List<String> codigos,
  }) async {
    final database = await _db;
    await database.transaction((transaccion) async {
      await transaccion.delete(
        'inmuebles_asignados_cache',
        where: 'usuario_id = ? AND rol = ?',
        whereArgs: [usuarioId, rol],
      );
      for (final codigo in codigos) {
        await transaccion.insert('inmuebles_asignados_cache', {
          'usuario_id': usuarioId,
          'rol': rol,
          'codigo': codigo,
        });
      }
      await _reconstruirInmuebles(transaccion, usuarioId, rol);
    });
  }

  Future<List<Map<String, dynamic>>> leerInventarios(
    String usuarioId,
    String rol,
  ) async {
    final filas = await (await _db).query(
      'inventarios_cache',
      columns: ['contenido'],
      where: 'usuario_id = ? AND rol = ?',
      whereArgs: [usuarioId, rol],
      orderBy: 'codigo',
    );
    return filas.map((fila) {
      final contenido = jsonDecode(fila['contenido']! as String);
      return Map<String, dynamic>.from(contenido as Map);
    }).toList();
  }

  Future<void> reemplazarInventarios({
    required String usuarioId,
    required String rol,
    required List<Map<String, dynamic>> inventarios,
  }) async {
    final database = await _db;
    await database.transaction((transaccion) async {
      await transaccion.delete(
        'inventarios_cache',
        where: 'usuario_id = ? AND rol = ?',
        whereArgs: [usuarioId, rol],
      );
      await transaccion.delete(
        'inmuebles_cache',
        where: 'usuario_id = ? AND rol = ?',
        whereArgs: [usuarioId, rol],
      );
      for (final inventario in inventarios) {
        await _guardarInventario(transaccion, usuarioId, rol, inventario);
      }
      await _reconstruirInmuebles(transaccion, usuarioId, rol);
    });
  }

  Future<void> combinarInventariosCache({
    required String usuarioId,
    required String rol,
    required List<Map<String, dynamic>> inventarios,
  }) async {
    final database = await _db;
    await database.transaction((transaccion) async {
      for (final inventario in inventarios) {
        await _guardarInventario(transaccion, usuarioId, rol, inventario);
      }
      await _reconstruirInmuebles(transaccion, usuarioId, rol);
    });
  }

  Future<void> guardarInventario({
    required String usuarioId,
    required String rol,
    required Map<String, dynamic> inventario,
  }) async {
    final database = await _db;
    await database.transaction((transaccion) async {
      await _guardarInventario(transaccion, usuarioId, rol, inventario);
      await _reconstruirInmuebles(transaccion, usuarioId, rol);
    });
  }

  Future<void> guardarPerfil(
    String usuarioId,
    Map<String, dynamic> perfil,
  ) async {
    await (await _db).insert('usuarios_cache', {
      'usuario_id': usuarioId,
      'perfil': jsonEncode(_jsonSeguro(perfil)),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> leerPerfil(String usuarioId) async {
    final filas = await (await _db).query(
      'usuarios_cache',
      columns: ['perfil'],
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      limit: 1,
    );
    if (filas.isEmpty) return null;

    final perfil = jsonDecode(filas.first['perfil']! as String);
    return Map<String, dynamic>.from(perfil as Map);
  }

  Future<void> _guardarInventario(
    DatabaseExecutor transaccion,
    String usuarioId,
    String rol,
    Map<String, dynamic> inventario,
  ) async {
    final id = inventario['documentId'];
    final codigo = inventario['codigo'];
    if (id is! String || codigo is! String) {
      throw const FormatException(
        'No se pudo guardar la copia local del inventario.',
      );
    }

    await transaccion.insert('inventarios_cache', {
      'usuario_id': usuarioId,
      'rol': rol,
      'id': id,
      'codigo': codigo,
      'contenido': jsonEncode(_jsonSeguro(inventario)),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _reconstruirInmuebles(
    DatabaseExecutor transaccion,
    String usuarioId,
    String rol,
  ) async {
    final inventarios = await transaccion.query(
      'inventarios_cache',
      columns: ['codigo', 'contenido'],
      where: 'usuario_id = ? AND rol = ?',
      whereArgs: [usuarioId, rol],
    );
    final inmuebles = <String, String>{};
    for (final fila in inventarios) {
      final codigo = fila['codigo']! as String;
      final contenido = jsonDecode(fila['contenido']! as String);
      final datos = Map<String, dynamic>.from(contenido as Map);
      final direccion = datos['direccion'];
      inmuebles[codigo] = direccion is String ? direccion : '';
    }
    final asignados = await transaccion.query(
      'inmuebles_asignados_cache',
      columns: ['codigo'],
      where: 'usuario_id = ? AND rol = ?',
      whereArgs: [usuarioId, rol],
    );
    for (final inmueble in asignados) {
      inmuebles.putIfAbsent(inmueble['codigo']! as String, () => '');
    }

    await transaccion.delete(
      'inmuebles_cache',
      where: 'usuario_id = ? AND rol = ?',
      whereArgs: [usuarioId, rol],
    );
    for (final inmueble in inmuebles.entries) {
      await transaccion.insert('inmuebles_cache', {
        'usuario_id': usuarioId,
        'rol': rol,
        'codigo': inmueble.key,
        'direccion': inmueble.value,
      });
    }
  }

  Object? _jsonSeguro(Object? valor) {
    if (valor is Timestamp) return valor.toDate().toIso8601String();
    if (valor is DateTime) return valor.toIso8601String();
    if (valor is Map) {
      return valor.map(
        (clave, dato) => MapEntry(clave.toString(), _jsonSeguro(dato)),
      );
    }
    if (valor is Iterable) return valor.map(_jsonSeguro).toList();
    return valor;
  }
}
