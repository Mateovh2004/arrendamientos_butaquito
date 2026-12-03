class CorreoGmailRequest {
  const CorreoGmailRequest({
    required this.destinatario,
    required this.rolDestinatario,
    required this.asunto,
    required this.cuerpoTexto,
  });

  final String destinatario;
  final String rolDestinatario;
  final String asunto;
  final String cuerpoTexto;

  Map<String, dynamic> toJson(String rawBase64Url) {
    return {'raw': rawBase64Url};
  }
}

class CorreoGmailResponse {
  const CorreoGmailResponse({
    required this.id,
    required this.threadId,
    required this.labelIds,
  });

  final String id;
  final String threadId;
  final List<String> labelIds;

  factory CorreoGmailResponse.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final threadId = json['threadId'];
    if (id is! String || threadId is! String) {
      throw const FormatException(
        'La respuesta de la API de Gmail no tiene el formato esperado.',
      );
    }

    final labelsRaw = json['labelIds'];
    final labels = labelsRaw is List
        ? labelsRaw.whereType<String>().toList()
        : const <String>[];

    return CorreoGmailResponse(id: id, threadId: threadId, labelIds: labels);
  }
}
