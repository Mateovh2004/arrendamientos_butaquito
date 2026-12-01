import 'package:flutter/material.dart';

import '../../../domain/models/datos_inventario.dart';
import '../../inventarios/view_models/inventario_view_model.dart';
import '../../inventarios/widgets/estado_conexion.dart';
import '../../inventarios/widgets/crear_inventario.dart';

class PantallaNuevoInmueble extends StatefulWidget {
  const PantallaNuevoInmueble({
    super.key,
    required this.viewModel,
    required this.usuarioId,
  });

  final InventarioViewModel viewModel;
  final String usuarioId;

  @override
  State<PantallaNuevoInmueble> createState() => _PantallaNuevoInmuebleState();
}

class _PantallaNuevoInmuebleState extends State<PantallaNuevoInmueble> {
  static const _azul = Color.fromARGB(255, 2, 0, 95);

  final _formKey = GlobalKey<FormState>();

  final _controladorFecha = TextEditingController();
  final _comentariosController = TextEditingController();
  final _direccionController = TextEditingController();
  String? _codigoSeleccionado;

  late final Stream<List<String>> _codigosAsignados = widget.viewModel
      .codigosDeInmueblesAsignados(widget.usuarioId);

  @override
  void dispose() {
    _controladorFecha.dispose();
    _comentariosController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  Future<void> _continuar(String tipo) async {
    if (!_formKey.currentState!.validate()) return;
    if (!widget.viewModel.conectado) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.avisoConexion)));
      return;
    }
    final codigo = _codigoSeleccionado;
    if (codigo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un inmueble asignado.')),
      );
      return;
    }

    final datos = DatosInventario(
      codigo: codigo,
      direccion: _direccionController.text.trim(),
      fecha: _controladorFecha.text.trim(),
      descripcion: _comentariosController.text.trim(),
      tipo: tipo,
    );

    final inventarioId = await widget.viewModel.crear(datos, widget.usuarioId);
    if (!mounted) return;
    if (inventarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.error ?? 'No se pudo guardar el inventario',
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CrearInventario(
          codigoInmueble: datos.codigo,
          datos: datos,
          inventarioId: inventarioId,
          usuarioId: widget.usuarioId,
          viewModel: widget.viewModel,
        ),
      ),
    );
  }

  Widget _botonTipo(String tipo, IconData icono) {
    return Expanded(
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) => ElevatedButton.icon(
          onPressed: widget.viewModel.guardando || !widget.viewModel.conectado
              ? null
              : () => _continuar(tipo),
          icon: Icon(icono),
          label: widget.viewModel.guardando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  'Inventario de $tipo',
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _azul,
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración de Inventario'),
        backgroundColor: _azul,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EstadoConexion(viewModel: widget.viewModel),
              const Text(
                'Selecciona un inmueble y define los detalles para comenzar la inspección.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<String>>(
                stream: _codigosAsignados,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'No se pudieron cargar los inmuebles asignados: ${snapshot.error}',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  final codigos = snapshot.data!;
                  if (codigos.isEmpty) {
                    return const Text(
                      'No tienes inmuebles asignados. Solicita al administrador que registre el inmueble y lo asigne a tu cuenta.',
                    );
                  }

                  final codigoActual = codigos.contains(_codigoSeleccionado)
                      ? _codigoSeleccionado
                      : null;
                  return DropdownButtonFormField<String>(
                    initialValue: codigoActual,
                    decoration: const InputDecoration(
                      labelText: 'Código del inmueble',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.home),
                    ),
                    items: [
                      for (final codigo in codigos)
                        DropdownMenuItem(value: codigo, child: Text(codigo)),
                    ],
                    onChanged: (codigo) {
                      setState(() => _codigoSeleccionado = codigo);
                    },
                    validator: (codigo) => codigo == null
                        ? 'Selecciona un inmueble asignado'
                        : null,
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _direccionController,
                decoration: const InputDecoration(
                  labelText: 'Dirección del inmueble',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Escribe la dirección del inmueble';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controladorFecha,
                decoration: const InputDecoration(
                  labelText: 'Fecha de la inspección (DD/MM/AAAA)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                validator: (valor) {
                  if (valor == null || valor.isEmpty) {
                    return 'Escribe la fecha de la inspección';
                  }
                  if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(valor.trim())) {
                    return 'Usa el formato DD/MM/AAAA';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text('Tipo de inventario', style: TextStyle(fontSize: 14)),
              Row(
                children: [
                  _botonTipo('Entrada', Icons.login),
                  const SizedBox(width: 12),
                  _botonTipo('Salida', Icons.logout),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Descripción',
                style: TextStyle(fontSize: 12, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _comentariosController,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Añade una descripción...',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _azul),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
