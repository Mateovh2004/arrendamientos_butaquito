import 'package:flutter/material.dart';

import '../view_models/inventario_view_model.dart';

class EstadoConexion extends StatelessWidget {
  const EstadoConexion({super.key, required this.viewModel});

  final InventarioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.conectado) return const SizedBox.shrink();

        final mensaje = viewModel.conexionVerificada
            ? 'Sin conexión. Mostrando la última copia guardada en este dispositivo. Crear, modificar, guardar y enviar requiere internet.'
            : 'Comprobando conexión. Las acciones que requieren internet están deshabilitadas por ahora.';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.wifi_off, color: Colors.brown),
              const SizedBox(width: 8),
              Expanded(child: Text(mensaje)),
            ],
          ),
        );
      },
    );
  }
}
