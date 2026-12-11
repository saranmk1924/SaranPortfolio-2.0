import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/contact_repository.dart';

enum ContactStatus { idle, sending, accepted, failed }

typedef ContactState = ({ContactStatus status, String? error});

class SendContact {
  const SendContact(this.message);
  final ContactMessage message;
}

class ContactBloc extends Bloc<SendContact, ContactState> {
  ContactBloc(this._repository)
    : super((status: ContactStatus.idle, error: null)) {
    on<SendContact>(_send);
  }

  final ContactRepository _repository;

  bool get isConfigured => _repository.isConfigured;

  ContactMessage? _pendingMessage;
  String? _pendingKey;

  Future<void> _send(SendContact event, Emitter<ContactState> emit) async {
    if (state.status == ContactStatus.sending || !isConfigured) return;
    if (_pendingMessage != event.message || _pendingKey == null) {
      final random = Random.secure();
      _pendingMessage = event.message;
      _pendingKey = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }

    emit((status: ContactStatus.sending, error: null));
    try {
      await _repository.send(event.message, _pendingKey!);
      _pendingMessage = null;
      _pendingKey = null;
      emit((status: ContactStatus.accepted, error: null));
    } on ContactFailure catch (error) {
      emit((status: ContactStatus.failed, error: error.message));
    } on Exception {
      emit((
        status: ContactStatus.failed,
        error: 'The message could not be confirmed. Please retry.',
      ));
    }
  }
}
