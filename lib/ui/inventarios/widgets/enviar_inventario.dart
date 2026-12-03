import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../view_models/inventario_view_model.dart';
import '../../../domain/models/inventario.dart';
import 'estado_conexion.dart';

class EnviarInventario extends StatefulWidget {
  final String codigoInmueble;
  final bool inventarioFinalizado;
  final InventarioViewModel viewModel;
  final Inventario? inventario;

  const EnviarInventario({
    super.key,
    required this.codigoInmueble,
    required this.inventarioFinalizado,
    required this.viewModel,
    this.inventario,
  });

  @override
  State<EnviarInventario> createState() => _EnviarInventarioState();
}

class _EnviarInventarioState extends State<EnviarInventario> {
  final _formKey = GlobalKey<FormState>();

  String rolSeleccionado = 'Inquilino';

  final TextEditingController _controladorCorreo = TextEditingController();
  final TextEditingController _controladorMensaje = TextEditingController();

  static const String _prefRol = 'pref_rol_destinatario_favorito';

  @override
  void initState() {
    super.initState();
    _cargarRolFavorito();
  }

  Future<void> _cargarRolFavorito() async {
    final prefs = await SharedPreferences.getInstance();
    final guardado = prefs.getString(_prefRol);
    if (guardado != null && mounted) {
      setState(() => rolSeleccionado = guardado);
    }
  }

  Future<void> _seleccionarRol(String rol) async {
    setState(() => rolSeleccionado = rol);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefRol, rol);
  }

  @override
  void dispose() {
    _controladorCorreo.dispose();
    _controladorMensaje.dispose();
    super.dispose();
  }

  Future<void> _procesarEnvio() async {
    if (!_formKey.currentState!.validate()) return;
    final destino = _controladorCorreo.text.trim();
    final ok = await widget.viewModel.enviarPorCorreo(
      destinatario: destino,
      rolDestinatario: rolSeleccionado,
      codigoInmueble: widget.codigoInmueble,
      inventarioFinalizado: widget.inventarioFinalizado,
      inventario: widget.inventario,
      mensajeAdicional: _controladorMensaje.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? Colors.green.shade700 : Colors.red.shade700,
        content: Text(
          ok
              ? 'Inventario enviado por Gmail a $destino'
              : (widget.viewModel.error ?? 'Error al enviar el inventario.'),
        ),
      ),
    );
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enviar Inventario'),
        backgroundColor: const Color.fromARGB(255, 2, 0, 95),
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EstadoConexion(viewModel: widget.viewModel),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset(
                        'assets/img/placeholders/casa1.jpg',
                        height: 160,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 160,
                            color: Colors.grey.shade300,
                            child: const Icon(
                              Icons.home,
                              size: 50,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Código: ${widget.codigoInmueble.isNotEmpty ? widget.codigoInmueble : "Sin código"}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Destinatario',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                Row(
                  children: ['Inquilino', 'Propietario', 'Asesor'].map((rol) {
                    final bool esSeleccionado = rolSeleccionado == rol;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: esSeleccionado
                                ? const Color.fromARGB(255, 2, 0, 95)
                                : Colors.white,
                            side: BorderSide(
                              color: esSeleccionado
                                  ? const Color.fromARGB(255, 2, 0, 95)
                                  : Colors.grey.shade400,
                            ),
                          ),
                          onPressed: widget.viewModel.guardando
                              ? null
                              : () => _seleccionarRol(rol),

                          child: Text(
                            rol,
                            style: TextStyle(
                              color: esSeleccionado
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Correo electrónico',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _controladorCorreo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'ejemplo@correo.com',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.isEmpty) {
                      return 'Escribe el correo del destinatario';
                    }
                    if (!valor.contains('@') || !valor.contains('.')) {
                      return 'El correo no tiene un formato válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const Text(
                  'Mensaje (opcional)',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _controladorMensaje,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Escribe un mensaje opcional...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                // Botón de envío
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 2, 0, 95),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed:
                      (widget.viewModel.esAdmin ||
                              widget.viewModel.esInventarista) &&
                          widget.inventarioFinalizado &&
                          widget.viewModel.conectado &&
                          !widget.viewModel.guardando
                      ? _procesarEnvio
                      : null,
                  child: widget.viewModel.guardando
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Enviar Inventario',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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
