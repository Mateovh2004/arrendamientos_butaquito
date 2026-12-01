import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../domain/models/datos_inventario.dart';
import '../../../domain/models/inventario.dart';
import '../../inmuebles/widgets/detalle_inmueble.dart';
import 'estado_conexion.dart';
import '../view_models/inventario_view_model.dart';

class CrearInventario extends StatefulWidget {
  const CrearInventario({
    super.key,
    required this.codigoInmueble,
    required this.datos,
    required this.inventarioId,
    required this.usuarioId,
    required this.viewModel,
    this.inventarioExistente,
  });

  final String codigoInmueble;
  final DatosInventario datos;
  final String inventarioId;
  final String usuarioId;
  final InventarioViewModel viewModel;
  final Inventario? inventarioExistente;

  @override
  State<CrearInventario> createState() => _CrearInventarioState();
}

class _CrearInventarioState extends State<CrearInventario> {
  static const _azul = Color.fromARGB(255, 2, 0, 95);
  static const _secciones = {
    'paredes': 'Paredes',
    'cocina': 'Cocina',
    'sala': 'Sala',
  };

  final _formKey = GlobalKey<FormState>();
  final _selectorImagenes = ImagePicker();
  late final TextEditingController _controladorCodigo;
  late final TextEditingController _controladorDireccion;
  late final TextEditingController _controladorFecha;
  late final TextEditingController _controladorDescripcion;
  late final Map<String, String?> _estados;
  late final Map<String, TextEditingController> _controladoresNovedades;
  late final Map<String, List<String>> _fotosExistentes;
  final Map<String, List<XFile>> _fotosNuevas = {
    'paredes': [],
    'cocina': [],
    'sala': [],
  };
  late String _tipo;

  bool get _editando => widget.inventarioExistente != null;

  @override
  void initState() {
    super.initState();
    final inventario = widget.inventarioExistente;
    _controladorCodigo = TextEditingController(text: widget.datos.codigo);
    _controladorDireccion = TextEditingController(text: widget.datos.direccion);
    _controladorFecha = TextEditingController(text: widget.datos.fecha);
    _controladorDescripcion = TextEditingController(
      text: widget.datos.descripcion,
    );
    _tipo = widget.datos.tipo;
    _estados = {
      for (final clave in _secciones.keys)
        clave: inventario?.secciones[clave]?.estado,
    };
    _controladoresNovedades = {
      for (final clave in _secciones.keys)
        clave: TextEditingController(
          text: inventario?.secciones[clave]?.novedades ?? '',
        ),
    };
    _fotosExistentes = {
      for (final clave in _secciones.keys)
        clave: List<String>.from(
          inventario?.secciones[clave]?.fotos ?? const [],
        ),
    };
  }

  @override
  void dispose() {
    _controladorCodigo.dispose();
    _controladorDireccion.dispose();
    _controladorFecha.dispose();
    _controladorDescripcion.dispose();
    for (final controller in _controladoresNovedades.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _agregarFotos(String seccion) async {
    final fuente = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (fuente == null) return;

    try {
      final nuevasFotos = <XFile>[];
      if (fuente == ImageSource.gallery) {
        nuevasFotos.addAll(
          await _selectorImagenes.pickMultiImage(
            imageQuality: 80,
            maxWidth: 1600,
            maxHeight: 1600,
          ),
        );
      } else {
        final foto = await _selectorImagenes.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (foto != null) nuevasFotos.add(foto);
      }

      if (!mounted || nuevasFotos.isEmpty) return;
      setState(() => _fotosNuevas[seccion]!.addAll(nuevasFotos));
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? 'No se pudieron abrir la cámara o la galería.',
          ),
        ),
      );
    }
  }

  Widget _datosGenerales() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Datos del inmueble',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _controladorCodigo,
          decoration: const InputDecoration(
            labelText: 'Código del inmueble',
            border: OutlineInputBorder(),
          ),
          validator: (valor) => valor == null || valor.trim().isEmpty
              ? 'Escribe el código del inmueble'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _controladorDireccion,
          decoration: const InputDecoration(
            labelText: 'Dirección',
            border: OutlineInputBorder(),
          ),
          validator: (valor) => valor == null || valor.trim().isEmpty
              ? 'Escribe la dirección del inmueble'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _controladorFecha,
          decoration: const InputDecoration(
            labelText: 'Fecha (DD/MM/AAAA)',
            border: OutlineInputBorder(),
          ),
          validator: (valor) {
            if (valor == null ||
                !RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(valor.trim())) {
              return 'Usa el formato DD/MM/AAAA';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _tipo,
          decoration: const InputDecoration(
            labelText: 'Tipo de inventario',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'Entrada', child: Text('Entrada')),
            DropdownMenuItem(value: 'Salida', child: Text('Salida')),
          ],
          onChanged: widget.viewModel.guardando
              ? null
              : (tipo) {
                  if (tipo != null) setState(() => _tipo = tipo);
                },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _controladorDescripcion,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Descripción',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _botonEstado(String seccion, String estado) {
    final seleccionado = _estados[seccion] == estado;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ElevatedButton(
          onPressed: widget.viewModel.guardando
              ? null
              : () => setState(() => _estados[seccion] = estado),
          style: ElevatedButton.styleFrom(
            backgroundColor: seleccionado ? _azul : null,
            foregroundColor: seleccionado ? Colors.white : null,
          ),
          child: Text(estado),
        ),
      ),
    );
  }

  Widget _seccion(String clave, String nombre) {
    final fotosNuevas = _fotosNuevas[clave]!;
    final fotosExistentes = _fotosExistentes[clave]!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              nombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Estado', style: TextStyle(fontSize: 14)),
            Row(
              children: [
                _botonEstado(clave, 'Bueno'),
                _botonEstado(clave, 'Regular'),
                _botonEstado(clave, 'Malo'),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.viewModel.guardando
                  ? null
                  : () => _agregarFotos(clave),
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Agregar fotos de evidencia'),
            ),
            if (fotosExistentes.isNotEmpty) ...[
              const Text('Fotos guardadas'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final url in fotosExistentes)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        url,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(
                              width: 88,
                              height: 88,
                              child: Icon(Icons.broken_image),
                            ),
                      ),
                    ),
                ],
              ),
            ],
            if (fotosNuevas.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < fotosNuevas.length; i++)
                    InputChip(
                      label: Text(fotosNuevas[i].name),
                      onDeleted: widget.viewModel.guardando
                          ? null
                          : () => setState(() => fotosNuevas.removeAt(i)),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _controladoresNovedades[clave],
              enabled: !widget.viewModel.guardando,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Novedades',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _guardarInventario() async {
    if (widget.viewModel.guardando) {
      return;
    }
    if (!widget.viewModel.conectado) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.viewModel.avisoConexion)));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_estados.values.any((estado) => estado == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona el estado de Paredes, Cocina y Sala.'),
        ),
      );
      return;
    }

    final datos = DatosInventario(
      codigo: _controladorCodigo.text.trim(),
      direccion: _controladorDireccion.text.trim(),
      fecha: _controladorFecha.text.trim(),
      descripcion: _controladorDescripcion.text.trim(),
      tipo: _tipo,
    );
    final secciones = {
      for (final clave in _secciones.keys)
        clave: {
          'estado': _estados[clave]!,
          'novedades': _controladoresNovedades[clave]!.text.trim(),
        },
    };
    final guardado = await widget.viewModel.guardarDetalle(
      inventarioId: widget.inventarioId,
      datos: datos,
      secciones: secciones,
      fotosExistentes: _fotosExistentes,
    );
    if (!mounted) return;

    if (!guardado) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.error ?? 'No se pudo guardar el inventario',
          ),
        ),
      );
      return;
    }

    final detalle = MaterialPageRoute<void>(
      builder: (context) => DetalleInmueble(
        codigo: datos.codigo,
        usuarioId: widget.usuarioId,
        viewModel: widget.viewModel,
      ),
    );
    if (_editando) {
      Navigator.of(context)
          .pushAndRemoveUntil(detalle, (route) => route.isFirst);
    } else {
      Navigator.of(context).push(detalle);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            _editando ? 'Editar inventario de $_tipo' : 'Inventario de $_tipo',
          ),
          backgroundColor: _azul,
          foregroundColor: Colors.white,
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EstadoConexion(viewModel: widget.viewModel),
                if (_editando) _datosGenerales(),
                for (final entry in _secciones.entries)
                  _seccion(entry.key, entry.value),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed:
                      widget.viewModel.guardando || !widget.viewModel.conectado
                      ? null
                      : _guardarInventario,
                  icon: widget.viewModel.guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    widget.viewModel.guardando
                        ? 'Guardando inventario...'
                        : _editando
                        ? 'Guardar cambios'
                        : 'Guardar inventario',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _azul,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
