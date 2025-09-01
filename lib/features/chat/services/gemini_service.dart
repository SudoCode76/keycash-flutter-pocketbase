import 'dart:async';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../../core/constants/ai_constants.dart';
import '../models/chat_message.dart';

class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal() {
    if (AiConstants.apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY no definido. Ejecuta con --dart-define=GEMINI_API_KEY=...');
    }
    _model = GenerativeModel(
      model: AiConstants.model,
      apiKey: AiConstants.apiKey,
      // CORREGIDO: Content.system recibe String
      systemInstruction: Content.system(AiConstants.systemPrompt),
    );
  }

  late final GenerativeModel _model;

  // Convierte historial de ChatMessage a contenidos para Gemini
  List<Content> _toHistory(List<ChatMessage> history) {
    return history.map((m) {
      final role = m.role == ChatRole.user ? 'user' : 'model';
      // CORREGIDO: Content usa argumentos posicionales (role, parts)
      return Content(role, [TextPart(m.text)]);
    }).toList();
  }

  // Llamada simple (no streaming)
  Future<String> generateReply({
    required String userMessage,
    required String financeContext,
    List<ChatMessage> history = const [],
  }) async {
    final contents = <Content>[
      // Pasamos el contexto como primer mensaje de "usuario" para este turno
      Content.text('Contexto financiero del usuario:\n$financeContext'),
      ..._toHistory(history),
      Content.text(userMessage),
    ];

    final res = await _model.generateContent(contents);
    final text = res.text ?? '';
    return text.trim();
  }

  // Llamada con streaming (onDelta recibe texto incremental)
  Future<String> generateReplyStream({
    required String userMessage,
    required String financeContext,
    List<ChatMessage> history = const [],
    void Function(String delta)? onDelta,
  }) async {
    final contents = <Content>[
      Content.text('Contexto financiero del usuario:\n$financeContext'),
      ..._toHistory(history),
      Content.text(userMessage),
    ];

    final stream = _model.generateContentStream(contents);
    final buffer = StringBuffer();

    await for (final event in stream) {
      final delta = event.text ?? '';
      if (delta.isNotEmpty) {
        buffer.write(delta);
        onDelta?.call(delta);
      }
    }

    return buffer.toString().trim();
  }
}