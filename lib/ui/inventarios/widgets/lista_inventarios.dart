import 'package:flutter/material.dart';

import '../../../data/services/inventario_service.dart';
import '../../../domain/models/usuario.dart';
import '../../../repositories/inventario_repository.dart';
import '../../inmuebles/widgets/nuevo_inmueble.dart';
import '../../inmuebles/widgets/detalle_inmueble.dart';
import 'estado_conexion.dart';
import '../view_models/inventario_view_model.dart';

class ListaInventarios extends StatefulWidget {
  final Usuario usuario;
  final Future<void> Function() onCerrarSesion;

  const ListaInventarios({
    super.key,
    required this.usuario,
    required this.onCerrarSesion,
  });

  @override
  State<ListaInventarios> createState() => _ListaInventariosState();
}

class _ListaInventariosState extends State<ListaInventarios> {
  final TextEditingController controladorCodigo = TextEditingController();
  late final InventarioRepository _inventarioRepository = InventarioRepository(
    InventarioService(),
    rol: widget.usuario.rol.name,
  );
  late final InventarioViewModel _inventarioViewModel = InventarioViewModel(
    _inventarioRepository,
  );
  late final Stream<List<String>> _codigosInmuebles = _inventarioRepository
      .codigosInmuebles(widget.usuario.uid);

  final List<String> imagenesInmuebles = [
    'assets/img/placeholders/casa1.jpg',
    'assets/img/placeholders/casa2.jpg',
  ];

  @override
  void dispose() {
    controladorCodigo.dispose();
    _inventarioViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.usuario.correo} (${widget.usuario.rol.name})'),
        backgroundColor: const Color.fromARGB(255, 2, 0, 95),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: widget.onCerrarSesion,
          ),
        ],
      ),
      body: Column(
        children: [
          EstadoConexion(viewModel: _inventarioViewModel),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.usuario.esAdmin
                      ? 'Todos los inmuebles'
                      : 'Mis inmuebles',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.usuario.esAdmin
                      ? 'Consulta los inventarios registrados'
                      : 'Gestiona las inspecciones',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controladorCodigo,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Código inmueble',
                    hintText: 'Ingrese el código',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<String>>(
              stream: _codigosInmuebles,
              builder: (context, snapshot) {
                if (snapshot.hasError && !snapshot.hasData) {
                  return Center(
                    child: Text(
                      'No se pudieron cargar los inmuebles: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final filtro = controladorCodigo.text.trim().toLowerCase();
                final codigos = (snapshot.data ?? [])
                    .where((codigo) => codigo.toLowerCase().contains(filtro))
                    .toList();
                if (codigos.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (snapshot.hasError)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'No se pudieron actualizar los inmuebles: ${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        Text(
                          filtro.isEmpty
                              ? _inventarioViewModel.conectado
                                    ? 'Aún no tienes inmuebles registrados.'
                                    : 'No hay una copia local de inmuebles para mostrar.'
                              : 'No se encontraron inmuebles con ese código.',
                        ),
                      ],
                    ),
                  );
                }

                final lista = ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: codigos.length,
                  itemBuilder: (context, index) {
                    final codigo = codigos[index];
                    final imagen =
                        imagenesInmuebles[index % imagenesInmuebles.length];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            imagen,
                            width: 400,
                            height: 300,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                          Text('Código: $codigo'),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DetalleInmueble(
                                    codigo: codigo,
                                    usuarioId: widget.usuario.uid,
                                    viewModel: _inventarioViewModel,
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'ver más',
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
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
      floatingActionButton: widget.usuario.esAdmin
          ? null
          : ListenableBuilder(
              listenable: _inventarioViewModel,
              builder: (context, _) => FloatingActionButton(
                onPressed: _inventarioViewModel.conectado
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PantallaNuevoInmueble(
                              viewModel: _inventarioViewModel,
                              usuarioId: widget.usuario.uid,
                            ),
                          ),
                        );
                      }
                    : null,
                backgroundColor: const Color.fromARGB(255, 2, 0, 95),
                child: const Icon(Icons.add),
              ),
            ),
    );
  }
}
