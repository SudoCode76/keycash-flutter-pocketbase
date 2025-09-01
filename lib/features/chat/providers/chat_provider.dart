import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
// CORREGIDO: carpeta "services" (no "service")
import '../services/gemini_service.dart';
import '../helpers/finance_context_builder.dart';

class ChatProvider extends ChangeNotifier {
  final _gemini = GeminiService();

  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  // Enviar mensaje (con streaming incremental)
  Future<void> sendMessage(String userText) async {
    if (userText.trim().isEmpty || _isLoading) return;

    _error = null;
    _isLoading = true;
    _messages.add(ChatMessage(role: ChatRole.user, text: userText));
    notifyListeners();

    try {
      // Construye contexto financiero del usuario (mes actual + anterior)
      final context = await FinanceContextBuilder.buildMonthlyContext();

      // Añade un placeholder del asistente para pintar streaming
      final assistantMsg = ChatMessage(role: ChatRole.assistant, text: '');
      _messages.add(assistantMsg);
      notifyListeners();

      // Historial reciente (opcionalmente limita a N turnos)
      final history = _messages
          .where((m) => m.role != ChatRole.system)
          .toList()
          .sublist(0, _messages.length - 1); // sin el placeholder actual

      await _gemini.generateReplyStream(
        userMessage: userText,
        financeContext: context,
        history: history,
        onDelta: (delta) {
          assistantMsg.text += delta;
          notifyListeners();
        },
      );
    } catch (e) {
      _error = 'No se pudo obtener respuesta: $e';
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _messages.clear();
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}