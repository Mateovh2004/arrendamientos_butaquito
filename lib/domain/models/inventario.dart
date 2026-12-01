class Inventario {
  const Inventario({
    required this.id,
    required this.codigo,
    required this.direccion,
    required this.fecha,
    required this.descripcion,
    required this.tipo,
    required this.estado,
    required this.secciones,
  });

  final String id;
  final String codigo;
  final String direccion;
  final String fecha;
  final String descripcion;
  final String tipo;
  final String estado;
  final Map<String, SeccionInventario> secciones;

  bool get finalizado => estado == 'finalizado';

  bool get completo => const ['paredes', 'cocina', 'sala'].every(
    (clave) =>
        const ['Bueno', 'Regular', 'Malo'].contains(secciones[clave]?.estado),
  );

  factory Inventario.fromMap(String id, Map<String, dynamic> datos) {
    String texto(String campo) {
      final valor = datos[campo];
      if (valor is! String) {
        throw FormatException('El campo "$campo" no es válido.');
      }
      return valor;
    }

    final detalle = datos['detalle'];
    if (detalle != null && detalle is! Map) {
      throw const FormatException('El detalle del inventario no es válido.');
    }

    final estado = datos['estado'] ?? 'borrador';
    if (estado is! String || !['borrador', 'finalizado'].contains(estado)) {
      throw const FormatException('El estado del inventario no es válido.');
    }

    final secciones = <String, SeccionInventario>{};
    if (detalle is Map) {
      for (final entrada in detalle.entries) {
        if (entrada.key is! String || entrada.value is! Map) {
          throw const FormatException(
            'Una sección del inventario no es válida.',
          );
        }
        secciones[entrada.key as String] = SeccionInventario.fromMap(
          Map<String, dynamic>.from(entrada.value as Map),
        );
      }
    }

    return Inventario(
      id: id,
      codigo: texto('codigo'),
      direccion: texto('direccion'),
      fecha: texto('fecha'),
      descripcion: texto('descripcion'),
      tipo: texto('tipo'),
      estado: estado,
      secciones: secciones,
    );
  }
}

class SeccionInventario {
  const SeccionInventario({
    required this.estado,
    required this.novedades,
    required this.fotos,
  });

  final String? estado;
  final String novedades;
  final List<String> fotos;

  factory SeccionInventario.fromMap(Map<String, dynamic> datos) {
    final estado = datos['estado'];
    final novedades = datos['novedades'] ?? '';
    final fotos = datos['fotos'] ?? const [];
    if (estado != null && estado is! String) {
      throw const FormatException('El estado de una sección no es válido.');
    }
    if (novedades is! String || fotos is! List) {
      throw const FormatException('Los datos de una sección no son válidos.');
    }

    return SeccionInventario(
      estado: estado as String?,
      novedades: novedades,
      fotos: fotos.map((foto) {
        if (foto is! String) {
          throw const FormatException('Una foto del inventario no es válida.');
        }
        return foto;
      }).toList(),
    );
  }
}
