import 'package:flutter/material.dart';

import '../../../domain/models/datos_inventario.dart';
import '../../../domain/models/inventario.dart';
import '../../inventarios/widgets/estado_conexion.dart';
import '../../inventarios/view_models/inventario_view_model.dart';
import '../../inventarios/widgets/crear_inventario.dart';
import '../../inventarios/widgets/enviar_inventario.dart';

class DetalleInmueble extends StatefulWidget {
  const DetalleInmueble({
    super.key,
    required this.codigo,
    required this.usuarioId,
    required this.viewModel,
  });

  final String codigo;
  final String usuarioId;
  final InventarioViewModel viewModel;

  @override
  State<DetalleInmueble> createState() => _DetalleInmuebleState();
}

class _DetalleInmuebleState extends State<DetalleInmueble> {
  static const _azul = Color.fromARGB(255, 2, 0, 95);
  static const _nombresSecciones = {
    'paredes': 'Paredes',
    'cocina': 'Cocina',
    'sala': 'Sala',
  };

  late final Stream<List<Inventario>> _inventarios = widget.viewModel
      .inventariosDeCodigo(widget.usuarioId, widget.codigo);

  Widget _dato(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: const TextStyle(color: Colors.grey)),
          Text(valor.isEmpty ? 'Sin información' : valor),
        ],
      ),
    );
  }

  Widget _seccion(String clave, String nombre, SeccionInventario detalle) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nombre,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text('Estado: ${detalle.estado ?? 'Sin marcar'}'),
          if (detalle.novedades.isNotEmpty)
            _dato('Novedades', detalle.novedades),
          if (detalle.fotos.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final url in detalle.fotos)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      url,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                            width: 96,
                            height: 96,
                            child: Icon(Icons.broken_image),
                          ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjeta(Inventario inventario) {
    final esBorrador = inventario.estado == 'borrador';
    final datos = DatosInventario(
      codigo: inventario.codigo,
      direccion: inventario.direccion,
      fecha: inventario.fecha,
      descripcion: inventario.descripcion,
      tipo: inventario.tipo,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Inventario de ${inventario.tipo}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _azul,
                    ),
                  ),
                ),
                if (widget.viewModel.esInventarista && esBorrador)
                  IconButton(
                    tooltip: 'Editar inventario',
                    onPressed: widget.viewModel.conectado
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CrearInventario(
                                  codigoInmueble: inventario.codigo,
                                  datos: datos,
                                  inventarioId: inventario.id,
                                  usuarioId: widget.usuarioId,
                                  viewModel: widget.viewModel,
                                  inventarioExistente: inventario,
                                ),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.edit),
                  ),
              ],
            ),
            _dato('Estado', inventario.finalizado ? 'Finalizado' : 'Borrador'),
            _dato('Código del inmueble', inventario.codigo),
            _dato('Fecha', inventario.fecha),
            _dato('Dirección', inventario.direccion),
            _dato('Descripción', inventario.descripcion),
            if (inventario.secciones.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Este inventario aún no se ha completado.'),
              )
            else
              for (final entry in _nombresSecciones.entries)
                if (inventario.secciones.containsKey(entry.key))
                  _seccion(
                    entry.key,
                    entry.value,
                    inventario.secciones[entry.key]!,
                  ),
            const SizedBox(height: 12),
            if (widget.viewModel.esInventarista && esBorrador)
              ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) => ElevatedButton.icon(
                  onPressed:
                      widget.viewModel.conectado &&
                          !widget.viewModel.guardando &&
                          inventario.completo
                      ? () async {
                          final finalizado = await widget.viewModel.finalizar(
                            inventario,
                          );
                          if (!context.mounted || finalizado) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.viewModel.error ??
                                    'No se pudo finalizar el inventario.',
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: widget.viewModel.guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: const Text('Finalizar inventario'),
                ),
              ),
            if ((widget.viewModel.esAdmin || widget.viewModel.esInventarista) &&
                inventario.finalizado)
              OutlinedButton.icon(
                onPressed: widget.viewModel.conectado
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EnviarInventario(
                              codigoInmueble: inventario.codigo,
                              inventarioFinalizado: inventario.finalizado,
                              viewModel: widget.viewModel,
                              inventario: inventario,
                            ),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.send),
                label: const Text('Enviar inventario'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del inmueble'),
        backgroundColor: _azul,
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) => Column(
          children: [
            EstadoConexion(viewModel: widget.viewModel),
            Expanded(
              child: StreamBuilder<List<Inventario>>(
                stream: _inventarios,
                builder: (context, snapshot) {
                  if (snapshot.hasError && !snapshot.hasData) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No se pudieron cargar los inventarios: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final inventarios = snapshot.data ?? [];
                  if (inventarios.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (snapshot.hasError)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'No se pudieron actualizar los inventarios: ${snapshot.error}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          Text(
                            widget.viewModel.conectado
                                ? 'No hay inventarios para este inmueble.'
                                : 'No hay una copia local de inventarios para este inmueble.',
                          ),
                        ],
                      ),
                    );
                  }

                  final lista = ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final inventario in inventarios)
                        _tarjeta(inventario),
                    ],
                  );
                  if (!snapshot.hasError) return lista;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'No se pudo actualizar desde el servidor. Se conserva la copia local. (${snapshot.error})',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(child: lista),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
