enum RemitenteMensajeIa { administrador, asistente }

class MensajeChatIa {
  const MensajeChatIa({required this.remitente, required this.contenido});

  final RemitenteMensajeIa remitente;
  final String contenido;
}
