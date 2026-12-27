sealed class ErreurTaches implements Exception {
  const ErreurTaches();
}

final class ErreurTransport extends ErreurTaches {
  const ErreurTransport(this.message);

  final String message;
}

final class RefusService extends ErreurTaches {
  const RefusService(this.code, this.message);

  final int code;
  final String message;
}

final class PanneService extends ErreurTaches {
  const PanneService(this.code, this.message);

  final int code;
  final String message;
}

final class ReponseInvalide extends ErreurTaches {
  const ReponseInvalide(this.message);

  final String message;
}

String messagePour(ErreurTaches erreur) => switch (erreur) {
  ErreurTransport(:final message) => 'Serveur injoignable : $message',
  RefusService(:final code, :final message) =>
    'Requête refusée ($code) : $message',
  PanneService(:final code, :final message) =>
    'Erreur du serveur ($code) : $message',
  ReponseInvalide() => 'Réponse du serveur invalide.',
};
